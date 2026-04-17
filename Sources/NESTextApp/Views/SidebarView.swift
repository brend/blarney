import SwiftUI
import NESTextCore

struct SidebarView: View {
    let groups: [ScriptGroup]
    let issues: [ValidationIssue]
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
            }
        }
        .listStyle(.sidebar)
    }
}
