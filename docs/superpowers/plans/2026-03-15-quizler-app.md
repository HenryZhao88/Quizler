# Quizler iOS Flashcard App — Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a fully offline iOS 26 SwiftUI flashcard app with SwiftData persistence, swipe-based study mode, bulk card import, and section-by-section learning progression.

**Architecture:** MVVM with `@Observable` ViewModels. Views use SwiftData's `@Query` for data fetching; ViewModels handle mutations and session state. `StudyViewModel` owns the full study session including a FIFO card queue, section progression, and mastery logic for two study modes.

**Tech Stack:** Swift 6, SwiftUI, SwiftData, Swift Testing framework (unit tests), xcodegen (project scaffolding), xcodebuild (build + test runner)

---

## File Structure

```
project.yml                             # xcodegen project definition
Quizler/
├── QuizlerApp.swift                    # App entry point + ModelContainer setup
├── Info.plist                          # App metadata
├── Models/
│   ├── Deck.swift                      # @Model Deck
│   ├── Card.swift                      # @Model Card
│   └── StudyMode.swift                 # StudyMode enum
├── Utilities/
│   ├── BulkImportParser.swift          # Pure func: String → [ParseLineResult]
│   └── Color+Hex.swift                 # Color(hex:) extension shared across all views
├── ViewModels/
│   ├── DeckListViewModel.swift         # @Observable: deck deletion helper
│   ├── DeckDetailViewModel.swift       # @Observable: study mode selection, card add/delete
│   ├── BulkImportViewModel.swift       # @Observable: parse input, hold pending cards
│   └── StudyViewModel.swift            # @Observable: full study session logic
├── Views/
│   ├── ContentView.swift               # Root NavigationStack container
│   ├── DeckListView.swift              # List of decks with progress rows
│   ├── DeckDetailView.swift            # Deck contents + progress + study button
│   ├── DeckCreationView.swift          # Create deck + add cards manually
│   ├── BulkImportView.swift            # Paste → parse → preview → confirm
│   ├── StudyView.swift                 # Study session container, state routing
│   └── StudyCardView.swift             # Flippable card with drag-to-swipe gesture
└── Components/
    ├── ProgressBarView.swift            # Reusable indigo/green progress bar
    └── SectionCompleteView.swift        # Section-complete and deck-complete interstitials
QuizlerTests/
├── BulkImportParserTests.swift          # All parser edge cases
└── StudyViewModelTests.swift            # Queue logic, mastery, section progression
```

---

## Chunk 1: Project Bootstrap & Data Models

### Task 1: Scaffold the Xcode Project with xcodegen

**Files:**
- Create: `project.yml`
- Create: `Quizler/Info.plist`

- [ ] **Step 1: Install xcodegen if not already installed**

```bash
brew install xcodegen
```

Expected: `xcodegen` command available.

- [ ] **Step 2: Write `project.yml`**

```yaml
name: Quizler
options:
  bundleIdPrefix: com.quizler
  deploymentTarget:
    iOS: "26.0"
  xcodeVersion: "16.0"
  createIntermediateGroups: true

targets:
  Quizler:
    type: application
    platform: iOS
    sources:
      - path: Quizler
    settings:
      base:
        SWIFT_VERSION: 6.0
        INFOPLIST_FILE: Quizler/Info.plist
        PRODUCT_BUNDLE_IDENTIFIER: com.quizler.app
        DEVELOPMENT_TEAM: ""
        CODE_SIGN_STYLE: Manual
        CODE_SIGNING_REQUIRED: NO
        CODE_SIGNING_ALLOWED: NO

  QuizlerTests:
    type: bundle.unit-test
    platform: iOS
    sources:
      - path: QuizlerTests
    dependencies:
      - target: Quizler
    settings:
      base:
        SWIFT_VERSION: 6.0
```

- [ ] **Step 3: Write `Quizler/Info.plist`**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>$(DEVELOPMENT_LANGUAGE)</string>
    <key>CFBundleExecutable</key>
    <string>$(EXECUTABLE_NAME)</string>
    <key>CFBundleIdentifier</key>
    <string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>$(PRODUCT_NAME)</string>
    <key>CFBundlePackageType</key>
    <string>$(PRODUCT_BUNDLE_PACKAGE_TYPE)</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>UIApplicationSceneManifest</key>
    <dict>
        <key>UIApplicationSupportsMultipleScenes</key>
        <false/>
    </dict>
    <key>UILaunchScreen</key>
    <dict/>
    <key>UISupportedInterfaceOrientations</key>
    <array>
        <string>UIInterfaceOrientationPortrait</string>
    </array>
</dict>
</plist>
```

- [ ] **Step 4: Create source directories**

```bash
mkdir -p Quizler/Models Quizler/Utilities Quizler/ViewModels Quizler/Views Quizler/Components
mkdir -p QuizlerTests
```

- [ ] **Step 5: Generate the Xcode project**

```bash
xcodegen generate
```

Expected: `Quizler.xcodeproj` created with no errors.

- [ ] **Step 6: Verify the project opens**

```bash
open Quizler.xcodeproj
```

Expected: Xcode opens the project without errors.

- [ ] **Step 7: Commit**

```bash
git init
echo ".superpowers/" >> .gitignore
echo "*.xcuserstate" >> .gitignore
echo "xcuserdata/" >> .gitignore
git add project.yml Quizler/Info.plist .gitignore
git commit -m "chore: scaffold xcode project via xcodegen"
```

---

### Task 2: Data Models

**Files:**
- Create: `Quizler/Models/Deck.swift`
- Create: `Quizler/Models/Card.swift`
- Create: `Quizler/Models/StudyMode.swift`
- Create: `QuizlerTests/ModelTests.swift`

- [ ] **Step 1: Write the failing tests**

```swift
// QuizlerTests/ModelTests.swift
import Testing
import SwiftData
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
```

- [ ] **Step 2: Run tests — expect failure (types not defined)**

```bash
xcodebuild test -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(error:|FAILED|passed|failed)"
```

Expected: compile error — `Deck`, `Card` not found.

- [ ] **Step 3: Write `Quizler/Models/StudyMode.swift`**

```swift
import Foundation

enum StudyMode: String, CaseIterable, Identifiable, Codable {
    case standard = "Standard"
    case longTermMemory = "Long-term Memory"

    var id: String { rawValue }
}
```

- [ ] **Step 4: Write `Quizler/Models/Deck.swift`**

```swift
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
```

- [ ] **Step 5: Write `Quizler/Models/Card.swift`**

```swift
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
```

- [ ] **Step 6: Run tests — expect pass**

```bash
xcodebuild test -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(error:|Test.*passed|Test.*failed|FAILED)"
```

Expected: `Test Suite 'ModelTests' passed`

- [ ] **Step 7: Commit**

```bash
git add Quizler/Models/
git add QuizlerTests/ModelTests.swift
git commit -m "feat: add Deck, Card, StudyMode SwiftData models"
```

---

### Task 3: App Entry Point

**Files:**
- Create: `Quizler/QuizlerApp.swift`
- Create: `Quizler/Views/ContentView.swift`

- [ ] **Step 1: Write `Quizler/QuizlerApp.swift`**

```swift
import SwiftUI
import SwiftData

@main
struct QuizlerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Deck.self, Card.self])
    }
}
```

- [ ] **Step 2: Write placeholder `Quizler/Views/ContentView.swift`**

```swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Text("Quizler")
                .navigationTitle("Quizler")
        }
    }
}
```

- [ ] **Step 3: Build to verify**

```bash
xcodebuild build -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(error:|BUILD SUCCEEDED|BUILD FAILED)"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 4: Commit**

```bash
git add Quizler/QuizlerApp.swift Quizler/Views/ContentView.swift
git commit -m "feat: add app entry point and placeholder ContentView"
```

---

## Chunk 2: BulkImportParser

### Task 4: BulkImportParser — Parse Text into Cards

**Files:**
- Create: `Quizler/Utilities/BulkImportParser.swift`
- Create: `QuizlerTests/BulkImportParserTests.swift`

- [ ] **Step 1: Write the failing tests**

```swift
// QuizlerTests/BulkImportParserTests.swift
import Testing
@testable import Quizler

struct BulkImportParserTests {

    @Test func parsesBasicLine() {
        let results = BulkImportParser.parse("Mitochondria | Powerhouse of the cell")
        #expect(results.count == 1)
        guard case .success(let card) = results[0] else {
            Issue.record("Expected success"); return
        }
        #expect(card.front == "Mitochondria")
        #expect(card.back == "Powerhouse of the cell")
    }

    @Test func trimsWhitespace() {
        let results = BulkImportParser.parse("  Front  |  Back  ")
        guard case .success(let card) = results[0] else {
            Issue.record("Expected success"); return
        }
        #expect(card.front == "Front")
        #expect(card.back == "Back")
    }

    @Test func ignoresBlankLines() {
        let input = "A | 1\n\n\nB | 2\n"
        let results = BulkImportParser.parse(input)
        #expect(results.count == 2)
    }

    @Test func marksLineWithoutPipeAsFailure() {
        let results = BulkImportParser.parse("no pipe here")
        guard case .failure(let line) = results[0] else {
            Issue.record("Expected failure"); return
        }
        #expect(line == "no pipe here")
    }

    @Test func handlesMultipleLinesWithMixed() {
        let input = """
        Good | Card
        bad line
        Also Good | Also a card
        """
        let results = BulkImportParser.parse(input)
        #expect(results.count == 3)
        guard case .success = results[0] else { Issue.record("Line 1 should succeed"); return }
        guard case .failure = results[1] else { Issue.record("Line 2 should fail"); return }
        guard case .success = results[2] else { Issue.record("Line 3 should succeed"); return }
    }

    @Test func validCardsFiltersFailures() {
        let input = "Good | Card\nbad line\nAlso | Good"
        let valid = BulkImportParser.validCards(from: input)
        #expect(valid.count == 2)
    }

    @Test func emptyFrontOrBackIsFailure() {
        let results1 = BulkImportParser.parse("| Back")
        let results2 = BulkImportParser.parse("Front |")
        guard case .failure = results1[0] else { Issue.record("Empty front should fail"); return }
        guard case .failure = results2[0] else { Issue.record("Empty back should fail"); return }
    }

    @Test func pipeOnlyDelimiterNoSpaceRequired() {
        // Pipe without surrounding spaces should still work
        let results = BulkImportParser.parse("Front|Back")
        guard case .success(let card) = results[0] else {
            Issue.record("Expected success"); return
        }
        #expect(card.front == "Front")
        #expect(card.back == "Back")
    }
}
```

- [ ] **Step 2: Run tests — expect failure (BulkImportParser not defined)**

```bash
xcodebuild test -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(error:|FAILED|passed|failed)"
```

Expected: compile error.

- [ ] **Step 3: Write `Quizler/Utilities/BulkImportParser.swift`**

```swift
import Foundation

struct ParsedCard {
    let front: String
    let back: String
}

enum ParseLineResult {
    case success(ParsedCard)
    case failure(String)
}

struct BulkImportParser {

    static func parse(_ text: String) -> [ParseLineResult] {
        text
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .map { parseLine($0) }
    }

    static func parseLine(_ line: String) -> ParseLineResult {
        guard let pipeIndex = line.firstIndex(of: "|") else {
            return .failure(line)
        }
        let front = String(line[line.startIndex..<pipeIndex])
            .trimmingCharacters(in: .whitespaces)
        let afterPipe = line.index(after: pipeIndex)
        let back = String(line[afterPipe...])
            .trimmingCharacters(in: .whitespaces)
        guard !front.isEmpty, !back.isEmpty else {
            return .failure(line)
        }
        return .success(ParsedCard(front: front, back: back))
    }

    static func validCards(from text: String) -> [ParsedCard] {
        parse(text).compactMap {
            if case .success(let card) = $0 { return card }
            return nil
        }
    }
}
```

- [ ] **Step 4: Run tests — expect all pass**

```bash
xcodebuild test -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(Test.*passed|Test.*failed|FAILED|SUCCEEDED)"
```

Expected: `BulkImportParserTests` — all 8 tests pass.

- [ ] **Step 5: Commit**

```bash
git add Quizler/Utilities/BulkImportParser.swift QuizlerTests/BulkImportParserTests.swift
git commit -m "feat: add BulkImportParser with full test coverage"
```

---

## Chunk 3: Deck List Screen

### Task 5: Color+Hex Utility + ProgressBarView Component

**Files:**
- Create: `Quizler/Utilities/Color+Hex.swift`
- Create: `Quizler/Components/ProgressBarView.swift`

- [ ] **Step 1: Write `Quizler/Utilities/Color+Hex.swift`**

```swift
import SwiftUI

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8) & 0xFF) / 255
        let b = Double(int & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
```

- [ ] **Step 2: Write `Quizler/Components/ProgressBarView.swift`**

```swift
import SwiftUI

struct ProgressBarView: View {
    let value: Double   // 0.0 – 1.0

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(.systemGray5))
                    .frame(height: 6)
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(hex: "#4ade80"))
                    .frame(width: geo.size.width * max(0, min(1, value)), height: 6)
            }
        }
        .frame(height: 6)
    }
}
```

- [ ] **Step 3: Build to verify**

```bash
xcodebuild build -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(error:|BUILD SUCCEEDED|BUILD FAILED)"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 4: Commit**

```bash
git add Quizler/Utilities/Color+Hex.swift Quizler/Components/ProgressBarView.swift
git commit -m "feat: add Color+Hex utility and reusable ProgressBarView component"
```

---

### Task 6: DeckListViewModel + DeckListView

**Files:**
- Create: `Quizler/ViewModels/DeckListViewModel.swift`
- Modify: `Quizler/Views/ContentView.swift`
- Create: `Quizler/Views/DeckListView.swift`

- [ ] **Step 1: Write `Quizler/ViewModels/DeckListViewModel.swift`**

```swift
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
```

- [ ] **Step 2: Write `Quizler/Views/DeckListView.swift`**

```swift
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
```

- [ ] **Step 3: Update `Quizler/Views/ContentView.swift`**

```swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            DeckListView()
                .navigationDestination(for: Deck.self) { deck in
                    DeckDetailView(deck: deck)
                }
        }
    }
}
```

- [ ] **Step 4: Build and run on simulator — verify**

```bash
xcodebuild build -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(error:|BUILD SUCCEEDED|BUILD FAILED)"
```

Expected: `BUILD SUCCEEDED`. Launch the app in the simulator. Verify:
- Empty state shows "No Decks Yet" message
- "+" button is visible in navigation bar

- [ ] **Step 5: Commit**

```bash
git add Quizler/ViewModels/DeckListViewModel.swift \
        Quizler/Views/DeckListView.swift \
        Quizler/Views/ContentView.swift
git commit -m "feat: add DeckListView with progress rows and empty state"
```

---

## Chunk 4: Deck Detail & Creation

### Task 7: DeckCreationView

**Files:**
- Create: `Quizler/Views/DeckCreationView.swift`

- [ ] **Step 1: Write `Quizler/Views/DeckCreationView.swift`**

```swift
import SwiftUI
import SwiftData

struct DeckCreationView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var deckName = ""
    @State private var pendingCards: [PendingCard] = []
    @State private var newFront = ""
    @State private var newBack = ""
    @State private var showingBulkImport = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Deck Name") {
                    TextField("e.g. Biology 101", text: $deckName)
                }

                Section("Cards") {
                    ForEach(pendingCards) { card in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(card.front).font(.subheadline)
                            Text(card.back).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { pendingCards.remove(atOffsets: $0) }

                    HStack {
                        VStack(spacing: 4) {
                            TextField("Front", text: $newFront)
                                .textFieldStyle(.roundedBorder)
                            TextField("Back", text: $newBack)
                                .textFieldStyle(.roundedBorder)
                        }
                        Button {
                            addCard()
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                        }
                        .disabled(newFront.trimmingCharacters(in: .whitespaces).isEmpty ||
                                  newBack.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }

                Section {
                    Button("Bulk Import…") {
                        showingBulkImport = true
                    }
                }
            }
            .navigationTitle("New Deck")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(deckName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .sheet(isPresented: $showingBulkImport) {
                BulkImportView { parsedCards in
                    pendingCards.append(contentsOf: parsedCards.map { PendingCard(front: $0.front, back: $0.back) })
                }
            }
        }
    }

    private func addCard() {
        let f = newFront.trimmingCharacters(in: .whitespaces)
        let b = newBack.trimmingCharacters(in: .whitespaces)
        guard !f.isEmpty, !b.isEmpty else { return }
        pendingCards.append(PendingCard(front: f, back: b))
        newFront = ""
        newBack = ""
    }

    private func save() {
        let deck = Deck(name: deckName.trimmingCharacters(in: .whitespaces))
        context.insert(deck)
        for pending in pendingCards {
            let card = Card(front: pending.front, back: pending.back)
            card.deck = deck
            deck.cards.append(card)
            context.insert(card)
        }
        try? context.save()
        dismiss()
    }
}

struct PendingCard: Identifiable {
    let id = UUID()
    let front: String
    let back: String
}
```

- [ ] **Step 2: Build to verify**

```bash
xcodebuild build -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(error:|BUILD SUCCEEDED|BUILD FAILED)"
```

Note: `BulkImportView` is referenced but not yet defined — this will be a forward-reference compile error. Create a stub first:

```swift
// Quizler/Views/BulkImportView.swift (stub — replaced in Chunk 5)
import SwiftUI

struct BulkImportView: View {
    let onImport: ([ParsedCard]) -> Void
    var body: some View { Text("Bulk Import") }
}
```

Run build again. Expected: `BUILD SUCCEEDED`

- [ ] **Step 3: Commit**

```bash
git add Quizler/Views/DeckCreationView.swift Quizler/Views/BulkImportView.swift
git commit -m "feat: add DeckCreationView with inline card entry and stub BulkImportView"
```

---

### Task 8: DeckDetailViewModel + DeckDetailView

**Files:**
- Create: `Quizler/ViewModels/DeckDetailViewModel.swift`
- Create: `Quizler/Views/DeckDetailView.swift`

- [ ] **Step 1: Write `Quizler/ViewModels/DeckDetailViewModel.swift`**

```swift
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
```

- [ ] **Step 2: Write `Quizler/Views/DeckDetailView.swift`**

```swift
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
```

Note: `StudyView` is referenced but not yet defined. Add a stub:

```swift
// Quizler/Views/StudyView.swift (stub — replaced in Chunk 7)
import SwiftUI

struct StudyView: View {
    let deck: Deck
    let mode: StudyMode
    var body: some View { Text("Study Mode Coming Soon") }
}
```

- [ ] **Step 3: Build to verify**

```bash
xcodebuild build -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(error:|BUILD SUCCEEDED|BUILD FAILED)"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 4: Manual smoke test in simulator**
  - Create a deck → navigate to DeckDetailView → verify progress bar + Study button + card list appear correctly
  - Add a card inline → verify it appears in the list

- [ ] **Step 5: Commit**

```bash
git add Quizler/ViewModels/DeckDetailViewModel.swift \
        Quizler/Views/DeckDetailView.swift \
        Quizler/Views/StudyView.swift
git commit -m "feat: add DeckDetailView with progress, study mode picker, and card management"
```

---

## Chunk 5: Bulk Import

### Task 9: BulkImportViewModel + BulkImportView

**Files:**
- Create: `Quizler/ViewModels/BulkImportViewModel.swift`
- Modify: `Quizler/Views/BulkImportView.swift` (replace stub)

- [ ] **Step 1: Write `Quizler/ViewModels/BulkImportViewModel.swift`**

```swift
import Observation
import Foundation

@Observable
final class BulkImportViewModel {
    var inputText: String = ""

    var parseResults: [ParseLineResult] {
        guard !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
        return BulkImportParser.parse(inputText)
    }

    var validCards: [ParsedCard] { parseResults.compactMap { if case .success(let c) = $0 { return c }; return nil } }
    var errorCount: Int { parseResults.filter { if case .failure = $0 { return true }; return false }.count }
    var hasValidCards: Bool { !validCards.isEmpty }
}
```

- [ ] **Step 2: Replace stub `Quizler/Views/BulkImportView.swift` with full implementation**

```swift
import SwiftUI

struct BulkImportView: View {
    let onImport: ([ParsedCard]) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = BulkImportViewModel()

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                // Input area
                VStack(alignment: .leading, spacing: 8) {
                    Text("Paste cards below — one per line:")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("Format: front | back")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                    TextEditor(text: $viewModel.inputText)
                        .font(.system(.body, design: .monospaced))
                        .frame(minHeight: 160)
                        .padding(8)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .padding()

                Divider()

                // Preview
                if !viewModel.parseResults.isEmpty {
                    List {
                        Section {
                            HStack {
                                Label("\(viewModel.validCards.count) cards ready", systemImage: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                if viewModel.errorCount > 0 {
                                    Spacer()
                                    Label("\(viewModel.errorCount) skipped", systemImage: "exclamationmark.triangle.fill")
                                        .foregroundStyle(.orange)
                                }
                            }
                            .font(.subheadline)
                        }

                        Section("Preview") {
                            ForEach(Array(viewModel.parseResults.enumerated()), id: \.offset) { _, result in
                                switch result {
                                case .success(let card):
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(card.front).font(.subheadline)
                                        Text(card.back).font(.caption).foregroundStyle(.secondary)
                                    }
                                case .failure(let line):
                                    Label(line, systemImage: "exclamationmark.triangle")
                                        .font(.caption)
                                        .foregroundStyle(.orange)
                                }
                            }
                        }
                    }
                }

                Spacer()
            }
            .navigationTitle("Bulk Import")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import \(viewModel.validCards.count) cards") {
                        onImport(viewModel.validCards)
                        dismiss()
                    }
                    .disabled(!viewModel.hasValidCards)
                }
            }
        }
    }
}
```

- [ ] **Step 3: Build to verify**

```bash
xcodebuild build -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(error:|BUILD SUCCEEDED|BUILD FAILED)"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 4: Manual smoke test in simulator**
  - Open DeckCreationView → tap "Bulk Import" → paste `Mitochondria | Powerhouse of the cell\nno pipe` → verify 1 card shown as valid, 1 shown as error → tap Import → verify card appears in pending list

- [ ] **Step 5: Commit**

```bash
git add Quizler/ViewModels/BulkImportViewModel.swift Quizler/Views/BulkImportView.swift
git commit -m "feat: add BulkImportView with live parse preview and error highlighting"
```

---

## Chunk 6: StudyViewModel

### Task 10: StudyViewModel — Core Queue & Mastery Logic

**Files:**
- Create: `Quizler/ViewModels/StudyViewModel.swift`
- Create: `QuizlerTests/StudyViewModelTests.swift`

- [ ] **Step 1: Write the failing tests**

```swift
// QuizlerTests/StudyViewModelTests.swift
import Testing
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

        vm.swipeRight() // recall count → 1, reinserted at 3
        // advance to it
        vm.swipeRight(); vm.swipeRight(); vm.swipeRight()
        #expect(vm.currentCard?.id == first.id)
        vm.swipeLeft() // reset recall count to 0

        // Now swipe right once more — should NOT master (count was reset)
        // first card is reinserted, advance to it
        vm.swipeRight(); vm.swipeRight()
        #expect(vm.currentCard?.id == first.id)
        vm.swipeRight()
        #expect(first.isMastered == false) // still not mastered, count reset to 0 then +1 = 1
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
}
```

- [ ] **Step 2: Run tests — expect failure (StudyViewModel not defined)**

```bash
xcodebuild test -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(error:|FAILED|passed|failed)"
```

Expected: compile error.

- [ ] **Step 3: Write `Quizler/ViewModels/StudyViewModel.swift`**

```swift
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
```

- [ ] **Step 4: Run tests — expect all pass**

```bash
xcodebuild test -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(Test.*passed|Test.*failed|FAILED|SUCCEEDED)"
```

Expected: All `StudyViewModelTests` pass.

- [ ] **Step 5: Commit**

```bash
git add Quizler/ViewModels/StudyViewModel.swift QuizlerTests/StudyViewModelTests.swift
git commit -m "feat: add StudyViewModel with queue logic, section progression, and both study modes"
```

---

## Chunk 7: Study UI

### Task 11: StudyCardView — Flip & Swipe

**Files:**
- Create: `Quizler/Views/StudyCardView.swift`

- [ ] **Step 1: Write `Quizler/Views/StudyCardView.swift`**

```swift
import SwiftUI

struct StudyCardView: View {
    let card: Card
    let isFlipped: Bool
    let onTap: () -> Void
    let onSwipeRight: () -> Void
    let onSwipeLeft: () -> Void

    @State private var dragOffset: CGSize = .zero
    @State private var isDragging = false

    private var swipeProgress: Double {
        Double(dragOffset.width) / 100.0
    }

    private var overlayOpacity: Double {
        min(abs(swipeProgress), 1.0)
    }

    var body: some View {
        ZStack {
            // Card body
            cardBody
                .offset(x: dragOffset.width, y: dragOffset.height * 0.1)
                .rotationEffect(.degrees(dragOffset.width / 20))
                .overlay {
                    // Green overlay (swipe right)
                    if dragOffset.width > 0 {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color(hex: "#4ade80").opacity(0.25))
                            .overlay(alignment: .trailing) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 44))
                                    .foregroundStyle(Color(hex: "#4ade80"))
                                    .padding(.trailing, 24)
                            }
                            .opacity(overlayOpacity)
                    }
                    // Red overlay (swipe left)
                    if dragOffset.width < 0 {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color(hex: "#f87171").opacity(0.25))
                            .overlay(alignment: .leading) {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 44))
                                    .foregroundStyle(Color(hex: "#f87171"))
                                    .padding(.leading, 24)
                            }
                            .opacity(overlayOpacity)
                    }
                }
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            dragOffset = value.translation
                            isDragging = true
                        }
                        .onEnded { value in
                            isDragging = false
                            handleSwipeEnd(translation: value.translation)
                        }
                )
                .onTapGesture {
                    if !isDragging { onTap() }
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.75), value: dragOffset)
        }
    }

    // MARK: - Card Face

    private var cardBody: some View {
        ZStack {
            frontFace.opacity(isFlipped ? 0 : 1)
            backFace.opacity(isFlipped ? 1 : 0)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 300)
        .background(Color(hex: "#1e1e2e"))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(alignment: .top) {
            // Indigo accent bar
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(hex: "#6366f1"))
                .frame(height: 4)
                .frame(maxWidth: .infinity)
                .mask(alignment: .top) {
                    VStack {
                        Rectangle().frame(height: 4)
                        Spacer()
                    }
                }
        }
        .shadow(color: .black.opacity(0.4), radius: 12, x: 0, y: 6)
        .rotation3DEffect(
            .degrees(isFlipped ? 180 : 0),
            axis: (x: 0, y: 1, z: 0)
        )
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: isFlipped)
    }

    private var frontFace: some View {
        VStack(spacing: 8) {
            Text("FRONT")
                .font(.system(.caption, design: .default, weight: .bold))
                .tracking(2)
                .foregroundStyle(Color(hex: "#6366f1"))
            Spacer()
            Text(card.front)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Spacer()
            Text("Tap to flip")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.3))
        }
        .padding()
    }

    private var backFace: some View {
        VStack(spacing: 8) {
            Text("BACK")
                .font(.system(.caption, design: .default, weight: .bold))
                .tracking(2)
                .foregroundStyle(Color(hex: "#6366f1"))
            Spacer()
            Text(card.back)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Spacer()
            HStack(spacing: 32) {
                Label("Don't know", systemImage: "xmark")
                    .font(.caption)
                    .foregroundStyle(Color(hex: "#f87171"))
                Label("Know it", systemImage: "checkmark")
                    .font(.caption)
                    .foregroundStyle(Color(hex: "#4ade80"))
            }
        }
        .padding()
        .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
    }

    // MARK: - Swipe Handling

    private func handleSwipeEnd(translation: CGSize) {
        let threshold: CGFloat = 80
        if translation.width > threshold {
            // Animate off-screen right then trigger action
            withAnimation(.easeOut(duration: 0.25)) {
                dragOffset = CGSize(width: 500, height: 0)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                dragOffset = .zero
                onSwipeRight()
            }
        } else if translation.width < -threshold {
            withAnimation(.easeOut(duration: 0.25)) {
                dragOffset = CGSize(width: -500, height: 0)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                dragOffset = .zero
                onSwipeLeft()
            }
        } else {
            // Snap back
            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                dragOffset = .zero
            }
        }
    }
}
```

- [ ] **Step 2: Build to verify**

```bash
xcodebuild build -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(error:|BUILD SUCCEEDED|BUILD FAILED)"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 3: Commit**

```bash
git add Quizler/Views/StudyCardView.swift
git commit -m "feat: add StudyCardView with 3D flip animation and swipe gesture"
```

---

### Task 12: SectionCompleteView

**Files:**
- Create: `Quizler/Components/SectionCompleteView.swift`

- [ ] **Step 1: Write `Quizler/Components/SectionCompleteView.swift`**

```swift
import SwiftUI

struct SectionCompleteView: View {
    let sectionNumber: Int      // 1-based section just completed
    let sectionCount: Int
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(Color(hex: "#4ade80"))
            VStack(spacing: 8) {
                Text("Section \(sectionNumber) Complete!")
                    .font(.title)
                    .fontWeight(.bold)
                if sectionNumber < sectionCount {
                    Text("Ready for section \(sectionNumber + 1)?")
                        .foregroundStyle(.secondary)
                }
            }
            Button {
                onNext()
            } label: {
                Label("Next Section", systemImage: "arrow.right.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(hex: "#6366f1"))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal, 40)
            Spacer()
        }
    }
}

struct DeckCompleteView: View {
    let onReset: () -> Void
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            Image(systemName: "star.fill")
                .font(.system(size: 72))
                .foregroundStyle(Color(hex: "#4ade80"))
            VStack(spacing: 8) {
                Text("Deck Complete!")
                    .font(.title)
                    .fontWeight(.bold)
                Text("You've mastered all cards.")
                    .foregroundStyle(.secondary)
            }
            VStack(spacing: 12) {
                Button {
                    onReset()
                } label: {
                    Label("Start Over", systemImage: "arrow.counterclockwise")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(hex: "#6366f1"))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                Button {
                    onBack()
                } label: {
                    Text("Back to Deck")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 40)
            Spacer()
        }
    }
}
```

- [ ] **Step 2: Build to verify**

```bash
xcodebuild build -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(error:|BUILD SUCCEEDED|BUILD FAILED)"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 3: Commit**

```bash
git add Quizler/Components/SectionCompleteView.swift
git commit -m "feat: add SectionCompleteView and DeckCompleteView interstitials"
```

---

### Task 13: StudyView — Replace Stub with Full Implementation

**Files:**
- Modify: `Quizler/Views/StudyView.swift` (replace stub)

- [ ] **Step 1: Replace stub `Quizler/Views/StudyView.swift`**

```swift
import SwiftUI
import SwiftData

struct StudyView: View {
    let deck: Deck
    let mode: StudyMode
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: StudyViewModel?
    @State private var showingResetConfirm = false

    var body: some View {
        Group {
            if let vm = viewModel {
                studyContent(vm: vm)
            } else {
                ProgressView()
                    .onAppear {
                        viewModel = StudyViewModel(deck: deck, mode: mode, context: context)
                    }
            }
        }
        .navigationTitle(deck.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(false)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showingResetConfirm = true
                } label: {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                }
            }
        }
        .confirmationDialog("Reset Progress?", isPresented: $showingResetConfirm, titleVisibility: .visible) {
            Button("Reset", role: .destructive) {
                viewModel?.reset()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All mastery progress for this deck will be cleared.")
        }
    }

    @ViewBuilder
    private func studyContent(vm: StudyViewModel) -> some View {
        switch vm.state {
        case .studying:
            studyingView(vm: vm)
        case .sectionComplete(let sectionNum):
            SectionCompleteView(
                sectionNumber: sectionNum,
                sectionCount: vm.sectionCount
            ) {
                vm.advanceToNextSection()
            }
        case .deckComplete:
            DeckCompleteView {
                vm.reset()
            } onBack: {
                dismiss()
            }
        }
    }

    private func studyingView(vm: StudyViewModel) -> some View {
        VStack(spacing: 0) {
            // Header
            VStack(spacing: 6) {
                HStack {
                    Text("Section \(vm.currentSectionIndex + 1) of \(vm.sectionCount)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("Deck: \(vm.deckMasteredCount) / \(vm.deckTotalCount) mastered")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                ProgressBarView(
                    value: vm.deckTotalCount > 0
                        ? Double(vm.deckMasteredCount) / Double(vm.deckTotalCount)
                        : 0
                )
            }
            .padding(.horizontal)
            .padding(.top, 12)
            .padding(.bottom, 8)

            Spacer()

            // Card
            if let card = vm.currentCard {
                StudyCardView(
                    card: card,
                    isFlipped: vm.isFlipped,
                    onTap: { vm.flip() },
                    onSwipeRight: { vm.swipeRight() },
                    onSwipeLeft: { vm.swipeLeft() }
                )
                .padding(.horizontal, 24)
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.9).combined(with: .opacity),
                    removal: .opacity
                ))
                .id(card.id)
            }

            Spacer()

            // Swipe hints
            HStack {
                Label("Don't know", systemImage: "arrow.left")
                    .font(.caption)
                    .foregroundStyle(Color(hex: "#f87171"))
                Spacer()
                Label("Know it", systemImage: "arrow.right")
                    .font(.caption)
                    .foregroundStyle(Color(hex: "#4ade80"))
            }
            .padding(.horizontal, 36)
            .padding(.bottom, 24)
        }
    }
}
```

- [ ] **Step 2: Build and run on simulator**

```bash
xcodebuild build -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(error:|BUILD SUCCEEDED|BUILD FAILED)"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 3: Full manual smoke test**

Create a deck with 12 cards (to get 2 sections). Verify:
  - [ ] Header shows "Section 1 of 2" and deck progress
  - [ ] Card renders face-up with "FRONT" label and indigo bar
  - [ ] Tap card → 3D flip animation shows "BACK" label
  - [ ] Swipe right → green overlay fades in, card flies off right, next card appears
  - [ ] Swipe left → red overlay fades in, card flies off left, card reappears 2 positions later
  - [ ] After all 10 in section 1 → "Section 1 Complete!" screen appears
  - [ ] Tap "Next Section" → section 2 loads with remaining 2 cards
  - [ ] After all 2 in section 2 → "Deck Complete!" screen
  - [ ] Tap "Start Over" → deck resets, all cards unmastered, back to studying
  - [ ] Reset button (toolbar) → confirmation dialog → resets progress

- [ ] **Step 4: Commit**

```bash
git add Quizler/Views/StudyView.swift
git commit -m "feat: implement StudyView with state routing, header progress, and interstitials"
```

---

## Chunk 8: Final Polish

### Task 14: Run full test suite and fix any failures

- [ ] **Step 1: Run all tests**

```bash
xcodebuild test -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(Test Suite|passed|failed|FAILED|SUCCEEDED)"
```

Expected: All `ModelTests`, `BulkImportParserTests`, and `StudyViewModelTests` pass.

- [ ] **Step 2: Fix any failures found, re-run until all green**

- [ ] **Step 3: Commit**

```bash
git add -A
git commit -m "fix: resolve any remaining test failures"
```

---

### Task 15: Build IPA for Sideloading

- [ ] **Step 1: Build release archive**

```bash
xcodebuild archive \
  -scheme Quizler \
  -destination 'generic/platform=iOS' \
  -archivePath build/Quizler.xcarchive \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  2>&1 | grep -E "(error:|ARCHIVE SUCCEEDED|ARCHIVE FAILED)"
```

Expected: `ARCHIVE SUCCEEDED`, archive at `build/Quizler.xcarchive`

- [ ] **Step 2: Export IPA**

```bash
xcodebuild -exportArchive \
  -archivePath build/Quizler.xcarchive \
  -exportPath build/QuizlerIPA \
  -exportOptionsPlist ExportOptions.plist
```

Write `ExportOptions.plist` first:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>ad-hoc</string>
    <key>signingStyle</key>
    <string>manual</string>
    <key>stripSwiftSymbols</key>
    <true/>
</dict>
</plist>
```

Expected: `Quizler.ipa` at `build/QuizlerIPA/Quizler.ipa`

- [ ] **Step 3: Commit ExportOptions.plist and add build/ to .gitignore**

```bash
echo "build/" >> .gitignore
git add ExportOptions.plist .gitignore
git commit -m "chore: add export options for IPA sideloading build"
```

---

### Task 16: Final verification commit

- [ ] **Step 1: Run full test suite one last time**

```bash
xcodebuild test -scheme Quizler \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  2>&1 | grep -E "(Test Suite|passed|failed|FAILED|SUCCEEDED)"
```

Expected: All tests pass.

- [ ] **Step 2: Final commit**

```bash
git add -A
git commit -m "chore: final passing state — all tests green, IPA buildable"
```
