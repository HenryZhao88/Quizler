import SwiftUI

struct BulkImportView: View {
    let onImport: ([ParsedCard]) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = BulkImportViewModel()

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                // Input area
                VStack(alignment: .leading, spacing: 8) {
                    Text("Paste cards below — one per line:")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("Format: front | back")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                    TextEditor(text: $viewModel.inputText)
                        .font(.system(.body, design: .monospaced))
                        .frame(minHeight: 160)
                        .padding(8)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .padding()

                Divider()

                // Preview
                if !viewModel.parseResults.isEmpty {
                    List {
                        Section {
                            HStack {
                                Label("\(viewModel.validCards.count) cards ready", systemImage: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                if viewModel.errorCount > 0 {
                                    Spacer()
                                    Label("\(viewModel.errorCount) skipped", systemImage: "exclamationmark.triangle.fill")
                                        .foregroundStyle(.orange)
                                }
                            }
                            .font(.subheadline)
                        }

                        Section("Preview") {
                            ForEach(Array(viewModel.parseResults.enumerated()), id: \.offset) { _, result in
                                switch result {
                                case .success(let card):
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(card.front).font(.subheadline)
                                        Text(card.back).font(.caption).foregroundStyle(.secondary)
                                    }
                                case .failure(let line):
                                    Label(line, systemImage: "exclamationmark.triangle")
                                        .font(.caption)
                                        .foregroundStyle(.orange)
                                }
                            }
                        }
                    }
                }

                Spacer()
            }
            .navigationTitle("Bulk Import")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import \(viewModel.validCards.count) cards") {
                        onImport(viewModel.validCards)
                        dismiss()
                    }
                    .disabled(!viewModel.hasValidCards)
                }
            }
        }
    }
}
