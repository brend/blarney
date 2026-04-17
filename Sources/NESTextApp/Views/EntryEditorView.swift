import SwiftUI

struct EntryEditorView: View {
    @Binding var editedText: String
    var onEditedTextChange: (String) -> Void

    var body: some View {
        TextEditor(text: $editedText)
            .font(.system(.body, design: .monospaced))
            .onChange(of: editedText) { _, newValue in
                onEditedTextChange(newValue)
            }
            .padding(4)
    }
}
