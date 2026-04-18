import AppKit
import SwiftUI
import UniformTypeIdentifiers
import NESTextCore

struct MainWindowView: View {
    @EnvironmentObject private var controller: ProjectController
    @StateObject private var browserVM = ScriptBrowserViewModel()
    @StateObject private var editorVM = EntryEditorViewModel()
    @State private var isShowingPreflightReport = false

    var body: some View {
        NavigationSplitView {
            SidebarView(
                groups: controller.groups,
                issues: controller.issues,
                issueRows: sidebarIssueRows,
                onIssueSelected: navigateToIssue,
                selectedGroupID: $browserVM.selectedGroupID
            )
        } content: {
            ScriptListView(
                entries: displayedEntries,
                controller: controller,
                selectedEntryID: $browserVM.selectedEntryID
            )
            .searchable(text: $browserVM.searchText, prompt: "Search key or text")
        } detail: {
            InspectorView(
                entry: selectedEntry,
                editedText: editedTextBinding,
                notesText: notesTextBinding,
                originalText: selectedEntry.map { controller.originalText(for: $0) } ?? "",
                issues: issuesForSelectedEntry
            )
        }
        .frame(minWidth: 1200, minHeight: 700)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Open ROM", action: openROM)
                Button("Load Project", action: loadProject)
                Button("Save Project", action: saveProject)
                Divider()
                Button("Import Script", action: importScript)
                    .disabled(controller.extractedScript == nil)
                Button("Export Script", action: exportScript)
                    .disabled(controller.extractedScript == nil)
                Divider()
                Button("Preflight", action: preflight)
                    .disabled(controller.extractedScript == nil)
                Button("Save ROM", action: saveROM)
                    .disabled(controller.extractedScript == nil)
                Button("Export IPS", action: exportIPS)
                    .disabled(controller.extractedScript == nil)
            }

            ToolbarItemGroup(placement: .automatic) {
                Menu("Filter") {
                    Toggle("Only Entries With Issues", isOn: $browserVM.showEntriesWithIssuesOnly)
                    Picker("Issue Scope", selection: $browserVM.issueFilter) {
                        ForEach(ScriptBrowserViewModel.IssueFilter.allCases) { filter in
                            Text(filter.title).tag(filter)
                        }
                    }
                }
            }
        }
        .onChange(of: browserVM.selectedEntryID) { _, _ in
            guard let selectedEntry else {
                editorVM.draftText = ""
                editorVM.draftNotes = ""
                return
            }
            editorVM.load(entry: selectedEntry, using: controller)
        }
        .onChange(of: displayedEntryIDs) { _, _ in
            ensureSelectedEntryIsVisible()
        }
        .sheet(isPresented: $isShowingPreflightReport) {
            ReinsertionPreflightView(report: controller.latestReinsertionReport)
        }
        .safeAreaInset(edge: .bottom) {
            HStack {
                Text(controller.statusMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if let romInfo = controller.romInfo {
                    Text("Mapper \(romInfo.mapper) • PRG \(romInfo.prgSize) bytes")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.thinMaterial)
        }
    }

    private var selectedEntry: ScriptEntry? {
        guard let id = browserVM.selectedEntryID else { return nil }
        return controller.entry(for: id)
    }

    private var issuesForSelectedEntry: [ValidationIssue] {
        guard let selectedEntry else { return [] }
        return controller.issues.filter { $0.entryID == selectedEntry.id }
    }

    private var displayedEntries: [ScriptEntry] {
        browserVM.entries(in: controller.extractedScript, issues: controller.issues)
    }

    private var displayedEntryIDs: [UUID] {
        displayedEntries.map(\.id)
    }

    private var sidebarIssueRows: [SidebarIssueRow] {
        let entryByID = Dictionary(uniqueKeysWithValues: (controller.extractedScript?.allEntries ?? []).map { ($0.id, $0) })

        return controller.issues.prefix(100).map { issue in
            let entry = issue.entryID.flatMap { entryByID[$0] }
            return SidebarIssueRow(
                id: issue.id,
                entryID: issue.entryID,
                entryKey: entry?.key ?? "Global",
                message: issue.message,
                severity: issue.severity
            )
        }
    }

    private var editedTextBinding: Binding<String> {
        Binding(
            get: { editorVM.draftText },
            set: { newValue in
                editorVM.draftText = newValue
                if let entryID = browserVM.selectedEntryID {
                    controller.updateEntry(entryID, editedText: newValue)
                }
            }
        )
    }

    private var notesTextBinding: Binding<String> {
        Binding(
            get: { editorVM.draftNotes },
            set: { newValue in
                editorVM.draftNotes = newValue
                if let entryID = browserVM.selectedEntryID {
                    controller.updateEntryNotes(entryID, notes: newValue)
                }
            }
        )
    }

    private func openROM() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = contentTypes(for: ["nes"])
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            controller.openROM(url: url)
            browserVM.restore(from: controller.project?.browserState)
            ensureSelectedEntryIsVisible()
        }
    }

    private func loadProject() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.nestextProject, .json]
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            controller.loadProject(from: url)
            browserVM.restore(from: controller.project?.browserState)
            ensureSelectedEntryIsVisible()
        }
    }

    private func saveProject() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.nestextProject]
        panel.nameFieldStringValue = "project.nestextproj"

        if panel.runModal() == .OK, let url = panel.url {
            controller.saveProject(to: url, browserState: browserVM.makeState())
        }
    }

    private func importScript() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = contentTypes(for: ["json", "csv"])
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            controller.importScripts(from: url)
            ensureSelectedEntryIsVisible()
        }
    }

    private func exportScript() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = contentTypes(for: ["json", "csv"])
        panel.nameFieldStringValue = "script-export.csv"

        if panel.runModal() == .OK, let url = panel.url {
            controller.exportScripts(to: url)
        }
    }

    private func preflight() {
        controller.runReinsertionPreflight()
        if controller.latestReinsertionReport != nil {
            isShowingPreflightReport = true
        }
    }

    private func saveROM() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = contentTypes(for: ["nes"])
        panel.nameFieldStringValue = "modified.nes"

        if panel.runModal() == .OK, let url = panel.url {
            controller.saveModifiedROM(to: url)
        }
    }

    private func exportIPS() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = contentTypes(for: ["ips"])
        panel.nameFieldStringValue = "changes.ips"

        if panel.runModal() == .OK, let url = panel.url {
            controller.exportIPSPatch(to: url)
        }
    }

    private func navigateToIssue(_ issue: SidebarIssueRow) {
        guard let entryID = issue.entryID else {
            return
        }

        if !displayedEntryIDs.contains(entryID) {
            browserVM.searchText = ""
            browserVM.showEntriesWithIssuesOnly = false
            browserVM.issueFilter = .all
        }

        browserVM.selectedEntryID = entryID
        if let groupID = controller.groupID(containing: entryID) {
            browserVM.selectedGroupID = groupID
        }
    }

    private func ensureSelectedEntryIsVisible() {
        if let selectedEntryID = browserVM.selectedEntryID,
           displayedEntryIDs.contains(selectedEntryID) {
            return
        }
        browserVM.selectedEntryID = displayedEntryIDs.first
    }

    private func contentTypes(for extensions: [String]) -> [UTType] {
        extensions.compactMap { UTType(filenameExtension: $0) }
    }
}
