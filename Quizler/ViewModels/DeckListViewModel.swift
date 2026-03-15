import SwiftData
import Observation

@Observable
final class DeckListViewModel {
    var showingCreateDeck = false

    func deleteDeck(_ deck: Deck, context: ModelContext) {
        context.delete(deck)
        try? context.save()
    }
}
