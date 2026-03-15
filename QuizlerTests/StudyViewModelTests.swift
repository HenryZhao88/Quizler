import Testing
import Foundation
import SwiftData
@testable import Quizler

@MainActor
struct StudyViewModelTests {

    // MARK: - Helpers

    func makeContainer() throws -> ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: Deck.self, Card.self, configurations: config)
    }

    func makeDeck(cardCount: Int, container: ModelContainer) -> Deck {
        let context = container.mainContext
        let deck = Deck(name: "Test")
        context.insert(deck)
        for i in 0..<cardCount {
            let card = Card(front: "Front \(i)", back: "Back \(i)")
            card.createdAt = Date(timeIntervalSinceReferenceDate: Double(i))
            card.deck = deck
            deck.cards.append(card)
            context.insert(card)
        }
        try? context.save()
        return deck
    }

    // MARK: - Init & Sectioning

    @Test func singleSectionForSmallDeck() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 5, container: container)
        let vm = StudyViewModel(deck: deck, mode: .standard, context: container.mainContext)
        #expect(vm.sectionCount == 1)
        #expect(vm.queue.count == 5)
    }

    @Test func multipleSectionsForLargeDeck() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 25, container: container)
        let vm = StudyViewModel(deck: deck, mode: .standard, context: container.mainContext)
        #expect(vm.sectionCount == 3)  // 10, 10, 5
    }

    @Test func startsAtFirstUnmasteredSection() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let deck = makeDeck(cardCount: 20, container: container)
        // Master the first 10 cards
        let sortedCards = deck.cards.sorted { $0.createdAt < $1.createdAt }
        for card in sortedCards.prefix(10) { card.isMastered = true }
        try? context.save()

        let vm = StudyViewModel(deck: deck, mode: .standard, context: context)
        #expect(vm.currentSectionIndex == 1)
        #expect(vm.queue.count == 10)
    }

    @Test func deckCompleteIfAllMastered() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let deck = makeDeck(cardCount: 3, container: container)
        for card in deck.cards { card.isMastered = true }
        try? context.save()

        let vm = StudyViewModel(deck: deck, mode: .standard, context: context)
        if case .deckComplete = vm.state { } else {
            Issue.record("Expected deckComplete state when all cards mastered")
        }
    }

    // MARK: - Standard Mode Swipe Right

    @Test func swipeRightMarksMastered() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 3, container: container)
        let vm = StudyViewModel(deck: deck, mode: .standard, context: container.mainContext)
        let firstCard = vm.currentCard!
        #expect(firstCard.isMastered == false)

        vm.swipeRight()

        #expect(firstCard.isMastered == true)
        #expect(vm.queue.count == 2)
    }

    @Test func swipeRightRemovesCardFromQueue() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 3, container: container)
        let vm = StudyViewModel(deck: deck, mode: .standard, context: container.mainContext)
        let first = vm.currentCard!

        vm.swipeRight()

        #expect(vm.currentCard?.id != first.id)
    }

    @Test func swipeRightResetsFlip() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 3, container: container)
        let vm = StudyViewModel(deck: deck, mode: .standard, context: container.mainContext)
        vm.flip()
        #expect(vm.isFlipped == true)

        vm.swipeRight()

        #expect(vm.isFlipped == false)
    }

    // MARK: - Standard Mode Swipe Left

    @Test func swipeLeftReinsertsTwoPositionsAhead() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 5, container: container)
        let vm = StudyViewModel(deck: deck, mode: .standard, context: container.mainContext)
        let first = vm.currentCard!

        vm.swipeLeft()

        // Card should be reinserted at position min(2, queue.count) = 2
        #expect(vm.queue.count == 5)  // same count, card reinserted
        #expect(vm.currentCard?.id != first.id)
        #expect(vm.queue[2].id == first.id)
    }

    @Test func swipeLeftOnTwoCardQueueReinsertAtEnd() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 2, container: container)
        let vm = StudyViewModel(deck: deck, mode: .standard, context: container.mainContext)
        let first = vm.currentCard!

        vm.swipeLeft()

        // queue had 2, removed first → queue has 1, insert at min(2,1)=1 → end
        #expect(vm.queue.count == 2)
        #expect(vm.queue[1].id == first.id)
    }

    // MARK: - Section Completion

    @Test func sectionCompletesWhenQueueEmptied() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 3, container: container)
        let vm = StudyViewModel(deck: deck, mode: .standard, context: container.mainContext)

        vm.swipeRight(); vm.swipeRight(); vm.swipeRight()

        if case .deckComplete = vm.state { } else {
            Issue.record("Expected deckComplete after exhausting single section")
        }
    }

    @Test func advancesToNextSectionAfterSectionComplete() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 12, container: container)
        let vm = StudyViewModel(deck: deck, mode: .standard, context: container.mainContext)
        #expect(vm.currentSectionIndex == 0)

        // Swipe right on all 10 in section 1
        for _ in 0..<10 { vm.swipeRight() }

        if case .sectionComplete = vm.state { } else {
            Issue.record("Expected sectionComplete after 10 correct swipes")
        }

        vm.advanceToNextSection()
        #expect(vm.currentSectionIndex == 1)
        #expect(vm.queue.count == 2)
        if case .studying = vm.state { } else {
            Issue.record("Expected studying state after advancing")
        }
    }

    // MARK: - Long-term Memory Mode

    @Test func longTermFirstCorrectReinserts() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 5, container: container)
        let vm = StudyViewModel(deck: deck, mode: .longTermMemory, context: container.mainContext)
        let first = vm.currentCard!

        vm.swipeRight()

        // First correct — should NOT be mastered yet
        #expect(first.isMastered == false)
        // Should be reinserted at min(3, queue.count) = 3
        #expect(vm.queue.count == 5)
        #expect(vm.queue[3].id == first.id)
    }

    @Test func longTermSecondCorrectMasters() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 5, container: container)
        let vm = StudyViewModel(deck: deck, mode: .longTermMemory, context: container.mainContext)
        let first = vm.currentCard!

        vm.swipeRight() // first recall — reinserted at index 3
        // advance to first card again by swiping through 3 others
        vm.swipeRight(); vm.swipeRight(); vm.swipeRight()
        // now `first` should be current card again
        #expect(vm.currentCard?.id == first.id)
        vm.swipeRight() // second recall

        #expect(first.isMastered == true)
    }

    @Test func longTermSwipeLeftResetsRecallCount() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 5, container: container)
        let vm = StudyViewModel(deck: deck, mode: .longTermMemory, context: container.mainContext)
        let first = vm.currentCard!

        // First correct swipe — recall count goes to 1, card reinserted
        vm.swipeRight()
        #expect(first.isMastered == false)

        // Advance through queue until `first` is current again
        while vm.currentCard?.id != first.id {
            vm.swipeRight()
        }

        // Swipe left resets recall count to 0
        vm.swipeLeft()

        // Advance until `first` is current again (it was reinserted at min(2, queue.count))
        while vm.currentCard?.id != first.id {
            vm.swipeRight()
        }

        // Swipe right once — recall count is now 1 (was reset by swipeLeft), not 2
        vm.swipeRight()
        #expect(first.isMastered == false, "Card should not be mastered after only 1 recall since reset")
    }

    // MARK: - Reset

    @Test func resetClearsAllMastery() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 3, container: container)
        let vm = StudyViewModel(deck: deck, mode: .standard, context: container.mainContext)
        vm.swipeRight(); vm.swipeRight()

        vm.reset()

        #expect(deck.cards.allSatisfy { !$0.isMastered })
        #expect(vm.currentSectionIndex == 0)
        if case .studying = vm.state { } else {
            Issue.record("Expected studying state after reset")
        }
    }

    // MARK: - Deck Progress

    @Test func deckProgressCountsCorrectly() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 5, container: container)
        let vm = StudyViewModel(deck: deck, mode: .standard, context: container.mainContext)
        #expect(vm.deckMasteredCount == 0)
        #expect(vm.deckTotalCount == 5)

        vm.swipeRight()
        #expect(vm.deckMasteredCount == 1)
    }

    @Test func swipeLeftResetsFlip() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 3, container: container)
        let vm = StudyViewModel(deck: deck, mode: .standard, context: container.mainContext)
        vm.flip()
        #expect(vm.isFlipped == true)

        vm.swipeLeft()

        #expect(vm.isFlipped == false)
    }

    @Test func advanceToNextSectionWithNoRemainingGoesToDeckComplete() throws {
        let container = try makeContainer()
        let deck = makeDeck(cardCount: 12, container: container)
        let vm = StudyViewModel(deck: deck, mode: .standard, context: container.mainContext)

        // Master all 10 in section 0
        for _ in 0..<10 { vm.swipeRight() }
        // State should be sectionComplete
        if case .sectionComplete = vm.state { } else {
            Issue.record("Expected sectionComplete after first section")
        }

        // Master all 2 in section 1
        vm.advanceToNextSection()
        vm.swipeRight(); vm.swipeRight()

        // Should be deckComplete
        if case .deckComplete = vm.state { } else {
            Issue.record("Expected deckComplete after all sections exhausted")
        }
    }
}
