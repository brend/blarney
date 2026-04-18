import Foundation
import NESTextCore

@MainActor
final class ScriptBrowserViewModel: ObservableObject {
    enum IssueFilter: String, CaseIterable, Identifiable {
        case all
        case errors
        case warnings
        case infos

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all:
                return "All"
            case .errors:
                return "Errors"
            case .warnings:
                return "Warnings"
            case .infos:
                return "Info"
            }
        }

        static func from(rawValue: String) -> IssueFilter {
            IssueFilter(rawValue: rawValue) ?? .all
        }
    }

    @Published var selectedGroupID: String?
    @Published var selectedEntryID: UUID?
    @Published var searchText: String = ""
    @Published var showEntriesWithIssuesOnly: Bool = false
    @Published var issueFilter: IssueFilter = .all

    func entries(in script: ExtractedScript?, issues: [ValidationIssue]) -> [ScriptEntry] {
        guard let script else { return [] }

        let baseEntries: [ScriptEntry]
        if let selectedGroupID {
            baseEntries = script.groups.first(where: { $0.id == selectedGroupID })?.entries ?? []
        } else {
            baseEntries = script.allEntries
        }

        let filteredBySearch = filterBySearch(baseEntries)
        return filterByIssueScope(filteredBySearch, issues: issues)
    }

    func makeState() -> BrowserQueryState {
        BrowserQueryState(
            selectedGroupID: selectedGroupID,
            selectedEntryID: selectedEntryID,
            searchText: searchText,
            showEntriesWithIssuesOnly: showEntriesWithIssuesOnly,
            issueFilter: issueFilter.rawValue
        )
    }

    func restore(from state: BrowserQueryState?) {
        selectedGroupID = state?.selectedGroupID
        selectedEntryID = state?.selectedEntryID
        searchText = state?.searchText ?? ""
        showEntriesWithIssuesOnly = state?.showEntriesWithIssuesOnly ?? false
        issueFilter = IssueFilter.from(rawValue: state?.issueFilter ?? IssueFilter.all.rawValue)
    }

    private func filterBySearch(_ entries: [ScriptEntry]) -> [ScriptEntry] {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return entries
        }

        let query = trimmed.lowercased()
        return entries.filter { entry in
            if entry.key.lowercased().contains(query) {
                return true
            }
            let escaped = EscapeTextSyntax.render(tokens: entry.editedTokens).lowercased()
            return escaped.contains(query)
        }
    }

    private func filterByIssueScope(_ entries: [ScriptEntry], issues: [ValidationIssue]) -> [ScriptEntry] {
        guard showEntriesWithIssuesOnly else {
            return entries
        }

        let issueEntryIDs: Set<UUID> = Set(
            issues
                .filter { includeIssue($0) }
                .compactMap(\.entryID)
        )
        return entries.filter { issueEntryIDs.contains($0.id) }
    }

    private func includeIssue(_ issue: ValidationIssue) -> Bool {
        switch issueFilter {
        case .all:
            return true
        case .errors:
            return issue.severity == .error
        case .warnings:
            return issue.severity == .warning
        case .infos:
            return issue.severity == .info
        }
    }
}
