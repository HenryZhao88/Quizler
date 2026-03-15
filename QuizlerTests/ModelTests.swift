// QuizlerTests/ModelTests.swift
import Testing
import SwiftData
import Foundation
@testable import Quizler

@MainActor
struct ModelTests {

    @Test func deckInitSetsDefaults() throws {
        let deck = Deck(name: "Biology")
        #expect(deck.name == "Biology")
        #expect(deck.cards.isEmpty)
        #expect(deck.id != UUID())  // non-zero UUID
    }

    @Test func cardInitSetsDefaults() throws {
        let card = Card(front: "Mitochondria", back: "Powerhouse of the cell")
        #expect(card.front == "Mitochondria")
        #expect(card.back == "Powerhouse of the cell")
        #expect(card.isMastered == false)
    }

    @Test func deckComputedProgress() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Deck.self, Card.self, configurations: config)
        let context = container.mainContext

        let deck = Deck(name: "Test")
        context.insert(deck)

        let c1 = Card(front: "A", back: "1"); c1.isMastered = true
        let c2 = Card(front: "B", back: "2"); c2.isMastered = false
        let c3 = Card(front: "C", back: "3"); c3.isMastered = false
        deck.cards = [c1, c2, c3]
        try context.save()

        #expect(deck.masteredCount == 1)
        #expect(deck.remainingCount == 2)
        #expect(deck.totalCount == 3)
    }
}
