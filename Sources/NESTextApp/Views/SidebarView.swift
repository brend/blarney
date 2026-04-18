import SwiftUI
import NESTextCore

struct SidebarIssueRow: Identifiable {
    let id: UUID
    let entryID: UUID?
    let entryKey: String
    let message: String
    let severity: ValidationIssue.Severity
}

struct SidebarView: View {
    let groups: [ScriptGroup]
    let issues: [ValidationIssue]
    let issueRows: [SidebarIssueRow]
    let onIssueSelected: (SidebarIssueRow) -> Void
    @Binding var selectedGroupID: String?

    var body: some View {
        List(selection: $selectedGroupID) {
            Section("Groups") {
                ForEach(groups) { group in
                    HStack {
                        Text(group.name)
                        Spacer()
                        Text("\(group.entries.count)")
                            .foregroundStyle(.secondary)
                    }
                    .tag(Optional(group.id))
                }
            }

            Section("Validation") {
                HStack {
                    Text("Errors")
                    Spacer()
                    Text("\(issues.filter { $0.severity == .error }.count)")
                        .foregroundStyle(.red)
                }
                HStack {
                    Text("Warnings")
                    Spacer()
                    Text("\(issues.filter { $0.severity == .warning }.count)")
                        .foregroundStyle(.orange)
                }

                if issueRows.isEmpty {
                    Text("No entry-level issues")
                        .foregroundStyle(.secondary)
                        .font(.caption)
                } else {
                    ForEach(issueRows.prefix(25)) { issue in
                        Button {
                            onIssueSelected(issue)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(tag(for: issue.severity))
                                        .font(.caption2)
                                        .foregroundStyle(color(for: issue.severity))
                                    Text(issue.entryKey)
                                        .font(.caption)
                                        .lineLimit(1)
                                }
                                Text(issue.message)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .listStyle(.sidebar)
    }

    private func tag(for severity: ValidationIssue.Severity) -> String {
        switch severity {
        case .info:
            return "INFO"
        case .warning:
            return "WARN"
        case .error:
            return "ERROR"
        }
    }

    private func color(for severity: ValidationIssue.Severity) -> Color {
        switch severity {
        case .info:
            return .blue
        case .warning:
            return .orange
        case .error:
            return .red
        }
    }
}
