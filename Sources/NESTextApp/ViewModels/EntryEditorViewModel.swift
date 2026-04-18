import Foundation
import NESTextCore

@MainActor
final class EntryEditorViewModel: ObservableObject {
    @Published var draftText: String = ""
    @Published var draftNotes: String = ""

    func load(entry: ScriptEntry, using controller: ProjectController) {
        draftText = controller.editedText(for: entry)
        draftNotes = controller.notes(for: entry)
    }
}
