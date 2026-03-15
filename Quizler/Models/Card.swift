import SwiftData
import Foundation

@Model
final class Card {
    @Attribute(.unique) var id: UUID
    var front: String
    var back: String
    var isMastered: Bool
    var createdAt: Date
    var deck: Deck?

    init(front: String, back: String) {
        self.id = UUID()
        self.front = front
        self.back = back
        self.isMastered = false
        self.createdAt = Date()
    }
}
