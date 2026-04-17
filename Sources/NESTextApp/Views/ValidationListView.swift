import SwiftUI
import NESTextCore

struct ValidationListView: View {
    let issues: [ValidationIssue]

    var body: some View {
        if issues.isEmpty {
            Text("No validation issues")
                .foregroundStyle(.secondary)
        } else {
            List(issues) { issue in
                HStack(alignment: .top, spacing: 8) {
                    Text(tag(for: issue.severity))
                        .foregroundStyle(color(for: issue.severity))
                    Text(issue.message)
                        .font(.caption)
                }
            }
            .frame(minHeight: 120)
        }
    }

    private func tag(for severity: ValidationIssue.Severity) -> String {
        switch severity {
        case .info:
            "INFO"
        case .warning:
            "WARN"
        case .error:
            "ERROR"
        }
    }

    private func color(for severity: ValidationIssue.Severity) -> Color {
        switch severity {
        case .info:
            .blue
        case .warning:
            .orange
        case .error:
            .red
        }
    }
}
