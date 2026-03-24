# Quizler — Flashcard App Design Spec

**Date:** 2026-03-15
**Platform:** iOS 26, SwiftUI
**Status:** Approved

---

## Overview

Quizler is a fully offline iOS flashcard app. Users create decks of flashcards manually or via bulk import, then study them in a swipe-based memorization mode. All data is stored locally using SwiftData. No accounts, cloud sync, or external dependencies.

---

## Technology Stack

| Concern | Choice |
|---|---|
| Language | Swift |
| UI Framework | SwiftUI |
| Persistence | SwiftData |
| Architecture | MVVM with `@Observable` ViewModels |
| Minimum iOS | iOS 26 |
| Distribution | IPA sideloading (no App Store requirement) |

---

## Data Models

### `Deck`
```swift
@Model class Deck {
    var id: UUID
    var name: String
    var createdAt: Date
    @Relationship(deleteRule: .cascade, inverse: \Card.deck) var cards: [Card] = []

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.createdAt = Date()
    }
}
```

### `Card`
```swift
@Model class Card {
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
```

**Notes:**
- `@Attribute(.unique)` on `Card.id` prevents SwiftData from recreating IDs unexpectedly.
- Explicit `inverse: \Card.deck` on the relationship prevents orphan cards.
- `Card.createdAt` is used to define a stable, deterministic card order within a deck (see Sectioning).
- Mastery state lives on `Card.isMastered`. No separate progress model needed.
- Progress (mastered / remaining / total) is computed from cards at runtime.
- Reset sets all `isMastered = false` on every card in the deck.
- Section index is ephemeral — lives in `StudyViewModel`, not persisted. Sessions always resume at the first section containing at least one unmastered card.

---

## Screens & Navigation

```
ContentView
  └── DeckListView
        ├── DeckDetailView (tap a deck)
        │     ├── StudyView (tap Study)
        │     └── (edit/delete cards inline)
        └── DeckCreationView (tap +)
              └── BulkImportView (tap Bulk Import)
```

### DeckListView
- Lists all decks
- Each row shows: deck name, progress bar, mastered/total count
- Tap a deck → DeckDetailView
- "+" button → DeckCreationView
- Swipe-to-delete on deck rows

### DeckDetailView
- Lists all cards in the deck (front + back preview)
- Progress summary: mastered count, remaining count, total, progress bar
- Study mode picker (Standard / Long-term Memory) displayed before the Study button
- "Study" button → StudyView, passing selected `StudyMode` enum to `StudyViewModel` at init
- Add individual card inline
- Swipe-to-delete on card rows
- "Bulk Import" button → BulkImportView

### DeckCreationView
- Text field for deck name
- Inline card addition (front/back fields + Add button)
- "Bulk Import" button → BulkImportView
- Save creates the `Deck` and all `Card` records in SwiftData

### BulkImportView
- Large multiline text area for pasting input
- Format: one card per line, `front | back`
- Delimiter: `|` (pipe only); leading/trailing whitespace on each side is trimmed
- Live parse preview: shows parsed card count and a list of front/back pairs
- Lines without `|` are flagged as parse errors in the preview and skipped on import
- "Import N cards" confirm button saves parsed cards to the deck
- When accessed from `DeckCreationView` (before the deck is saved): parsed cards are held in an in-memory list on `DeckCreationView`; they are written to SwiftData only when the user taps Save on `DeckCreationView`
- When accessed from `DeckDetailView` (deck already exists): parsed cards are written to SwiftData immediately on confirm

### StudyView
- Accented card style: indigo top bar, bold "FRONT" / "BACK" label
- Header shows: "Section 2 of 4", "4 / 10" within section, and "Deck: 34 / 80 mastered"
- Progress bar filling from left (green)
- Tap card → 3D Y-axis flip animation (180° rotation)
- Swipe right → "Know it" (green overlay fades in during drag)
- Swipe left → "Don't know" (red overlay fades in during drag)
- Reset button (toolbar) → confirms, then clears all progress and restarts
- Section complete screen between sections ("Section 2 complete! → Next Section")
- Deck complete screen at end ("All done! → Reset or Back")
- If all cards in the deck have `isMastered == true` when StudyView opens, it navigates directly to the deck-complete screen without showing any cards
- Mode selector (Standard / Long-term Memory) shown on `DeckDetailView` before tapping Study; selected mode is passed to `StudyViewModel` as a `StudyMode` enum at init time

---

## Study Mode Logic

### Sectioning
- Cards are sorted by `Card.createdAt` ascending to define a stable, deterministic order
- Sorted cards are partitioned into chunks of 10 (last chunk may be smaller)
- On session start, `StudyViewModel` finds the first section index where at least one card has `isMastered == false`

### Queue Management
- The active section's unmastered cards are loaded into an ordered array queue
- Queue behaves as a FIFO list: the current card is always `queue.first`
- Swipes mutate the queue (remove from front, optionally reinsert) rather than advancing an index pointer

### Standard Mode (1 correct recall)
- **Swipe right:** remove `queue.first`, set `card.isMastered = true` (written to SwiftData)
- **Swipe left:** remove `queue.first`, reinsert card at `min(2, queue.count)` (after removal, so queue is already shorter)

### Long-term Memory Mode (2 correct recalls)
- `StudyViewModel` maintains an ephemeral `[UUID: Int]` dictionary (`cardRecallCount`); default value for any key is `0`
- **First correct swipe:** remove `queue.first`, increment `cardRecallCount[card.id]` to 1, reinsert card at `min(3, queue.count)`
- **Second correct swipe:** remove `queue.first`, set `card.isMastered = true`, remove from queue (not reinserted)
- **Swipe left:** remove `queue.first`, reset `cardRecallCount[card.id] = 0`, reinsert card at `min(2, queue.count)`
- `cardRecallCount` is not persisted — it resets if the user leaves and re-enters the study session

### Section Completion
- When queue empties → show "Section N complete" interstitial
- "Next Section" → load next section's unmastered cards into queue, increment section index
- If no remaining sections with unmastered cards → show "Deck complete" screen

### Reset
- Confirmation dialog
- Sets `card.isMastered = false` for all cards in deck (batch SwiftData write)
- Clears `cardRecallCount` dictionary (`cardRecallCount.removeAll()`)
- Resets `currentSectionIndex` to 0 in ViewModel, rebuilds queue from section 0

---

## UI & Animations

### Card Flip
- State: `isFlipped: Bool` on `StudyViewModel`
- `isFlipped` resets to `false` whenever the current card advances (after any swipe action), so the next card always renders face-up
- Tap anywhere on card toggles `isFlipped`
- `.rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))`
- Front face: visible when `rotation < 90°` (not flipped)
- Back face: visible when `rotation >= 90°` (flipped), uses `.rotation3DEffect` of 180° to compensate for mirroring
- Animation: `.spring(response: 0.5, dampingFraction: 0.8)`

### Swipe Gesture
- `DragGesture` on the card
- While dragging: card translates horizontally, green/red overlay opacity scales with `abs(translation.width) / 100`
- On release:
  - If `translation.width > 80` → trigger "know it" action, animate card off-screen right
  - If `translation.width < -80` → trigger "don't know" action, animate card off-screen left
  - Otherwise → snap back to center with spring animation
- Next card slides in from a slight scale/opacity transition

### Color Palette
- Background: system background (dark-mode friendly)
- Card background: `#1e1e2e`
- Accent / section bar: Indigo (`#6366f1`)
- Know it: Green (`#4ade80`)
- Don't know: Red (`#f87171`)
- Progress bar fill: Green (`#4ade80`)

---

## Progress Tracking

Shown on `DeckDetailView` (not a separate screen):
- Mastered count
- Remaining count
- Total card count
- Linear progress bar (mastered / total)

Also shown inline in `StudyView` header: "Deck: N / M mastered"

No session history, timestamps, or miss counts tracked.

---

## Bulk Import Format

```
Mitochondria | Powerhouse of the cell
H2O | Water
```

- Delimiter: `|` (pipe character); whitespace on either side is trimmed
- One card per line
- Blank lines are ignored
- Lines without `|` are flagged as parse errors in the preview and skipped on import

---

## Out of Scope

- Cloud sync or accounts
- Spaced repetition scheduling (SRS)
- Card images or rich text
- Multiple users / profiles
- Export or sharing
- Notifications or reminders
- Shuffle mode
