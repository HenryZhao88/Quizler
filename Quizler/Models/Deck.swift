import SwiftData
import Foundation

@Model
final class Deck {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date
    @Relationship(deleteRule: .cascade, inverse: \Card.deck) var cards: [Card] = []

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.createdAt = Date()
    }

    var masteredCount: Int { cards.filter(\.isMastered).count }
    var totalCount: Int { cards.count }
    var remainingCount: Int { totalCount - masteredCount }
}
