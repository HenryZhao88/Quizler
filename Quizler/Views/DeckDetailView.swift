import SwiftUI
import SwiftData

struct DeckDetailView: View {
    let deck: Deck
    @Environment(\.modelContext) private var context
    @State private var viewModel = DeckDetailViewModel()

    private var sortedCards: [Card] {
        deck.cards.sorted { $0.createdAt < $1.createdAt }
    }

    var body: some View {
        List {
            // Progress section
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Label("\(deck.masteredCount) mastered", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Spacer()
                        Label("\(deck.remainingCount) remaining", systemImage: "circle")
                            .foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                    if deck.totalCount > 0 {
                        ProgressBarView(value: Double(deck.masteredCount) / Double(deck.totalCount))
                    }
                    Text("\(deck.totalCount) cards total")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            // Study section
            Section("Study") {
                Picker("Mode", selection: $viewModel.selectedMode) {
                    ForEach(StudyMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

                Button {
                    viewModel.showingStudy = true
                } label: {
                    Label("Study Now", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(hex: "#6366f1"))
                .disabled(deck.totalCount == 0)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            }

            // Cards section
            Section {
                ForEach(sortedCards) { card in
                    CardRowView(card: card)
                }
                .onDelete { indexSet in
                    indexSet.forEach { viewModel.deleteCard(sortedCards[$0], context: context) }
                }
            } header: {
                HStack {
                    Text("Cards")
                    Spacer()
                    Button("Bulk Import") {
                        viewModel.showingBulkImport = true
                    }
                    .font(.caption)
                }
            }

            // Add card inline
            Section("Add Card") {
                HStack {
                    VStack(spacing: 4) {
                        TextField("Front", text: $viewModel.newFront)
                            .textFieldStyle(.roundedBorder)
                        TextField("Back", text: $viewModel.newBack)
                            .textFieldStyle(.roundedBorder)
                    }
                    Button {
                        viewModel.addCard(to: deck, context: context)
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                    .disabled(viewModel.newFront.trimmingCharacters(in: .whitespaces).isEmpty ||
                              viewModel.newBack.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .navigationTitle(deck.name)
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(isPresented: $viewModel.showingStudy) {
            StudyView(deck: deck, mode: viewModel.selectedMode)
        }
        .sheet(isPresented: $viewModel.showingBulkImport) {
            BulkImportView { parsedCards in
                for parsed in parsedCards {
                    let card = Card(front: parsed.front, back: parsed.back)
                    card.deck = deck
                    deck.cards.append(card)
                    context.insert(card)
                }
                try? context.save()
            }
        }
    }
}

private struct CardRowView: View {
    let card: Card

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(card.front).font(.subheadline)
                Text(card.back).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if card.isMastered {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
    }
}
