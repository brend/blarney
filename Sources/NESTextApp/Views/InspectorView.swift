import SwiftUI
import NESTextCore

struct InspectorView: View {
    let entry: ScriptEntry?
    @Binding var editedText: String
    let originalText: String
    let issues: [ValidationIssue]
    let onEditedTextChange: (String) -> Void

    var body: some View {
        Group {
            if let entry {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        GroupBox("Entry") {
                            VStack(alignment: .leading, spacing: 8) {
                                LabeledContent("Key", value: entry.key)
                                LabeledContent("Offset", value: String(format: "0x%04X", entry.sourceOffset))
                                LabeledContent("Length", value: "\(entry.sourceLength) bytes")
                                if let bank = entry.sourceBank {
                                    LabeledContent("Bank", value: "\(bank)")
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        GroupBox("Original") {
                            Text(originalText)
                                .font(.system(.body, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 4)
                        }

                        GroupBox("Edited") {
                            EntryEditorView(editedText: $editedText, onEditedTextChange: onEditedTextChange)
                                .frame(minHeight: 180)
                        }

                        GroupBox("Validation") {
                            ValidationListView(issues: issues)
                        }
                    }
                    .padding()
                }
            } else {
                ContentUnavailableView("No Entry Selected", systemImage: "text.cursor")
            }
        }
    }
}
