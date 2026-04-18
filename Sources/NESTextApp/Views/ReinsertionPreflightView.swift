import SwiftUI
import NESTextCore

struct ReinsertionPreflightView: View {
    let report: ReinsertionReport?

    var body: some View {
        NavigationStack {
            Group {
                if let report {
                    List {
                        Section("Summary") {
                            LabeledContent("Changed Entries", value: "\(report.changedEntries.count)")
                            LabeledContent("Warnings", value: "\(report.warnings.count)")
                            LabeledContent("Errors", value: "\(report.errors.count)")
                        }

                        Section("Warnings") {
                            if report.warnings.isEmpty {
                                Text("No warnings")
                                    .foregroundStyle(.secondary)
                            } else {
                                ForEach(report.warnings, id: \.self) { warning in
                                    Text(warning)
                                        .font(.caption)
                                }
                            }
                        }

                        Section("Errors") {
                            if report.errors.isEmpty {
                                Text("No errors")
                                    .foregroundStyle(.secondary)
                            } else {
                                ForEach(report.errors, id: \.self) { error in
                                    Text(error)
                                        .font(.caption)
                                }
                            }
                        }
                    }
                } else {
                    ContentUnavailableView("No Preflight Report", systemImage: "exclamationmark.bubble")
                }
            }
            .navigationTitle("Reinsertion Preflight")
        }
        .frame(minWidth: 620, minHeight: 420)
    }
}
