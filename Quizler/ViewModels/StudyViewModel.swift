import SwiftData
import Observation
import Foundation

enum StudySessionState {
    case studying
    case sectionComplete(Int)   // 1-based section number just completed
    case deckComplete
}

@Observable
@MainActor
final class StudyViewModel {
    private(set) var deck: Deck
    private(set) var mode: StudyMode
    private let context: ModelContext

    // Section management
    private(set) var sections: [[Card]] = []
    private(set) var currentSectionIndex: Int = 0

    // FIFO queue — current card is always queue.first
    private(set) var queue: [Card] = []

    // Card flip state
    private(set) var isFlipped: Bool = false

    // Long-term memory recall tracking (ephemeral)
    private var cardRecallCount: [UUID: Int] = [:]

    // Session state
    private(set) var state: StudySessionState = .studying

    // MARK: - Computed

    var currentCard: Card? { queue.first }
    var sectionCount: Int { sections.count }

    var deckMasteredCount: Int { deck.cards.filter(\.isMastered).count }
    var deckTotalCount: Int { deck.cards.count }

    /// Total card count in the current section (mastered + unmastered)
    var currentSectionTotalCount: Int {
        guard currentSectionIndex < sections.count else { return 0 }
        return sections[currentSectionIndex].count
    }

    /// Number of cards mastered in the current section
    var currentSectionMasteredCount: Int {
        guard currentSectionIndex < sections.count else { return 0 }
        return sections[currentSectionIndex].filter(\.isMastered).count
    }

    // MARK: - Init

    init(deck: Deck, mode: StudyMode, context: ModelContext) {
        self.deck = deck
        self.mode = mode
        self.context = context
        setupSections()
    }

    // MARK: - Setup

    private func setupSections() {
        let sorted = deck.cards.sorted { $0.createdAt < $1.createdAt }
        sections = stride(from: 0, to: sorted.count, by: 10).map {
            Array(sorted[$0..<min($0 + 10, sorted.count)])
        }

        // If all cards are mastered, go straight to deckComplete
        if deck.cards.allSatisfy(\.isMastered) {
            state = .deckComplete
            return
        }

        // Start at first section with unmastered cards
        currentSectionIndex = sections.firstIndex { $0.contains { !$0.isMastered } } ?? 0
        loadCurrentSection()
    }

    private func loadCurrentSection() {
        guard currentSectionIndex < sections.count else {
            state = .deckComplete
            return
        }
        queue = sections[currentSectionIndex].filter { !$0.isMastered }
    }

    // MARK: - Flip

    func flip() {
        isFlipped.toggle()
    }

    // MARK: - Swipe Actions

    func swipeRight() {
        guard let card = queue.first else { return }
        queue.removeFirst()
        isFlipped = false

        switch mode {
        case .standard:
            card.isMastered = true
            try? context.save()
            evaluateSectionCompletion()

        case .longTermMemory:
            let recallCount = (cardRecallCount[card.id] ?? 0) + 1
            cardRecallCount[card.id] = recallCount
            if recallCount >= 2 {
                card.isMastered = true
                try? context.save()
                evaluateSectionCompletion()
            } else {
                let insertIndex = min(3, queue.count)
                queue.insert(card, at: insertIndex)
            }
        }
    }

    func swipeLeft() {
        guard let card = queue.first else { return }
        queue.removeFirst()
        isFlipped = false
        cardRecallCount[card.id] = 0
        let insertIndex = min(2, queue.count)
        queue.insert(card, at: insertIndex)
    }

    // MARK: - Section Progression

    private func evaluateSectionCompletion() {
        guard queue.isEmpty else { return }
        // Check if any later section has unmastered cards
        let remaining = sections.dropFirst(currentSectionIndex + 1)
        if remaining.contains(where: { $0.contains { !$0.isMastered } }) {
            state = .sectionComplete(currentSectionIndex + 1)  // 1-based
        } else {
            state = .deckComplete
        }
    }

    func advanceToNextSection() {
        cardRecallCount.removeAll()
        // Find next section with unmastered cards
        for i in (currentSectionIndex + 1)..<sections.count {
            let unmastered = sections[i].filter { !$0.isMastered }
            if !unmastered.isEmpty {
                currentSectionIndex = i
                queue = unmastered
                state = .studying
                return
            }
        }
        state = .deckComplete
    }

    // MARK: - Reset

    func reset() {
        for card in deck.cards { card.isMastered = false }
        cardRecallCount.removeAll()
        try? context.save()
        currentSectionIndex = 0
        state = .studying
        setupSections()
    }
}
