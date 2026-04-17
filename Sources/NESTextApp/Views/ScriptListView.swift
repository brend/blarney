import SwiftUI
import NESTextCore

struct ScriptListView: View {
    let entries: [ScriptEntry]
    let controller: ProjectController
    @Binding var selectedEntryID: UUID?

    var body: some View {
        List(selection: $selectedEntryID) {
            ForEach(entries) { entry in
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.key)
                        .font(.headline)
                    Text(controller.editedText(for: entry))
                        .lineLimit(1)
                        .foregroundStyle(.secondary)
                }
                .tag(Optional(entry.id))
            }
        }
    }
}
