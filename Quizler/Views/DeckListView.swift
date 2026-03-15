import SwiftUI
import SwiftData

struct DeckListView: View {
    @Query(sort: \Deck.createdAt, order: .forward) private var decks: [Deck]
    @Environment(\.modelContext) private var context
    @State private var viewModel = DeckListViewModel()

    var body: some View {
        List {
            ForEach(decks) { deck in
                NavigationLink(value: deck) {
                    DeckRowView(deck: deck)
                }
            }
            .onDelete { indexSet in
                indexSet.forEach { viewModel.deleteDeck(decks[$0], context: context) }
            }
        }
        .navigationTitle("Quizler")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    viewModel.showingCreateDeck = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $viewModel.showingCreateDeck) {
            DeckCreationView()
        }
        .overlay {
            if decks.isEmpty {
                ContentUnavailableView(
                    "No Decks Yet",
                    systemImage: "rectangle.stack",
                    description: Text("Tap + to create your first deck.")
                )
            }
        }
    }
}

private struct DeckRowView: View {
    let deck: Deck

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(deck.name)
                .font(.headline)
            if deck.totalCount > 0 {
                HStack {
                    ProgressBarView(value: Double(deck.masteredCount) / Double(deck.totalCount))
                    Text("\(deck.masteredCount) / \(deck.totalCount)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize()
                }
            } else {
                Text("No cards yet")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
