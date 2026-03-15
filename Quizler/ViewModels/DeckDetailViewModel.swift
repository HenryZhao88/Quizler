import SwiftData
import Observation

@Observable
final class DeckDetailViewModel {
    var selectedMode: StudyMode = .standard
    var showingStudy = false
    var showingBulkImport = false
    var showingAddCard = false
    var newFront = ""
    var newBack = ""

    func addCard(to deck: Deck, context: ModelContext) {
        let f = newFront.trimmingCharacters(in: .whitespaces)
        let b = newBack.trimmingCharacters(in: .whitespaces)
        guard !f.isEmpty, !b.isEmpty else { return }
        let card = Card(front: f, back: b)
        card.deck = deck
        deck.cards.append(card)
        context.insert(card)
        try? context.save()
        newFront = ""
        newBack = ""
    }

    func deleteCard(_ card: Card, context: ModelContext) {
        context.delete(card)
        try? context.save()
    }
}
