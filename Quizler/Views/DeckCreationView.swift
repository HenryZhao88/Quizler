import SwiftUI
import SwiftData

struct DeckCreationView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var deckName = ""
    @State private var pendingCards: [PendingCard] = []
    @State private var newFront = ""
    @State private var newBack = ""
    @State private var showingBulkImport = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Deck Name") {
                    TextField("e.g. Biology 101", text: $deckName)
                }

                Section("Cards") {
                    ForEach(pendingCards) { card in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(card.front).font(.subheadline)
                            Text(card.back).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { pendingCards.remove(atOffsets: $0) }

                    HStack {
                        VStack(spacing: 4) {
                            TextField("Front", text: $newFront)
                                .textFieldStyle(.roundedBorder)
                            TextField("Back", text: $newBack)
                                .textFieldStyle(.roundedBorder)
                        }
                        Button {
                            addCard()
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                        }
                        .disabled(newFront.trimmingCharacters(in: .whitespaces).isEmpty ||
                                  newBack.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }

                Section {
                    Button("Bulk Import…") {
                        showingBulkImport = true
                    }
                }
            }
            .navigationTitle("New Deck")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(deckName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .sheet(isPresented: $showingBulkImport) {
                BulkImportView { parsedCards in
                    pendingCards.append(contentsOf: parsedCards.map { PendingCard(front: $0.front, back: $0.back) })
                }
            }
        }
    }

    private func addCard() {
        let f = newFront.trimmingCharacters(in: .whitespaces)
        let b = newBack.trimmingCharacters(in: .whitespaces)
        guard !f.isEmpty, !b.isEmpty else { return }
        pendingCards.append(PendingCard(front: f, back: b))
        newFront = ""
        newBack = ""
    }

    private func save() {
        let deck = Deck(name: deckName.trimmingCharacters(in: .whitespaces))
        context.insert(deck)
        for pending in pendingCards {
            let card = Card(front: pending.front, back: pending.back)
            card.deck = deck
            deck.cards.append(card)
            context.insert(card)
        }
        try? context.save()
        dismiss()
    }
}

struct PendingCard: Identifiable {
    let id = UUID()
    let front: String
    let back: String
}
