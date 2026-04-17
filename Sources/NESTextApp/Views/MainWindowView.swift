import AppKit
import SwiftUI
import UniformTypeIdentifiers
import NESTextCore

struct MainWindowView: View {
    @EnvironmentObject private var controller: ProjectController
    @StateObject private var browserVM = ScriptBrowserViewModel()
    @StateObject private var editorVM = EntryEditorViewModel()

    var body: some View {
        NavigationSplitView {
            SidebarView(
                groups: controller.groups,
                issues: controller.issues,
                selectedGroupID: $browserVM.selectedGroupID
            )
        } content: {
            ScriptListView(
                entries: browserVM.entries(in: controller.extractedScript),
                controller: controller,
                selectedEntryID: $browserVM.selectedEntryID
            )
        } detail: {
            InspectorView(
                entry: selectedEntry,
                editedText: $editorVM.draftText,
                originalText: selectedEntry.map { controller.originalText(for: $0) } ?? "",
                issues: issuesForSelectedEntry,
                onEditedTextChange: { newText in
                    if let entry = selectedEntry {
                        controller.updateEntry(entry.id, editedText: newText)
                    }
                }
            )
        }
        .frame(minWidth: 1200, minHeight: 700)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Open ROM", action: openROM)
                Button("Load Project", action: loadProject)
                Button("Save Project", action: saveProject)
                Divider()
                Button("Save ROM", action: saveROM)
                    .disabled(controller.extractedScript == nil)
                Button("Export IPS", action: exportIPS)
                    .disabled(controller.extractedScript == nil)
            }
        }
        .onChange(of: browserVM.selectedEntryID) { _, _ in
            guard let selectedEntry else {
                editorVM.draftText = ""
                return
            }
            editorVM.load(entry: selectedEntry, using: controller)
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
        return controller.extractedScript?.allEntries.first { $0.id == id }
    }

    private var issuesForSelectedEntry: [ValidationIssue] {
        guard let selectedEntry else { return [] }
        return controller.issues.filter { $0.entryID == selectedEntry.id }
    }

    private func openROM() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = contentTypes(for: ["nes"])
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            controller.openROM(url: url)
        }
    }

    private func loadProject() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.nestextProject, .json]
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            controller.loadProject(from: url)
        }
    }

    private func saveProject() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.nestextProject]
        panel.nameFieldStringValue = "project.nestextproj"

        if panel.runModal() == .OK, let url = panel.url {
            controller.saveProject(to: url)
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

    private func contentTypes(for extensions: [String]) -> [UTType] {
        extensions.compactMap { UTType(filenameExtension: $0) }
    }
}
