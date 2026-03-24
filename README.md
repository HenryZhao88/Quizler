# Quizler

A fully offline iOS flashcard study application built with SwiftUI and SwiftData. Quizler provides an efficient, scientifically-informed approach to memorization through spaced repetition and progressive mastery tracking.

## Overview

Quizler is designed for iOS 26+ and offers a complete offline study experience with no external dependencies or cloud synchronization. The application employs a swipe-based interface with sophisticated study algorithms to optimize learning retention.

## Key Features

### Study Modes
- **Standard Mode**: Cards are mastered after one correct recall
- **Long-term Memory Mode**: Requires two correct recalls for mastery, implementing spaced repetition principles

### UI
- Intuitive swipe-based card interaction (right for "know it", left for "don't know")
- 3D card flip animations with tap-to-reveal functionality
- Real-time progress visualization with section and deck-level tracking
- Visual feedback overlays during swipe gestures
- Clean, dark-mode friendly design with custom color palette

### Data Management
- Complete offline functionality using SwiftData persistence
- Bulk import capability via pipe-delimited text format (`front | back`)
- Hierarchical organization with decks containing collections of cards
- Deterministic card ordering based on creation timestamps

### Study Algorithm
- Section-based learning with 10 cards per section
- FIFO queue management for optimal card presentation
- Intelligent card reinsertion based on performance
- Session state preservation and resume capability
- Comprehensive progress tracking and statistics

## Technical Architecture

### Tech Stack
- **Language**: Swift 6.0
- **UI Framework**: SwiftUI
- **Persistence**: SwiftData
- **Architecture**: MVVM with @Observable ViewModels
- **Minimum iOS**: iOS 26.0
- **Distribution**: IPA sideloading (no App Store dependency)

### Project Structure
```
Quizler/
├── Models/
│   ├── Deck.swift              # Core deck data model
│   ├── Card.swift              # Flashcard data model
│   └── StudyMode.swift         # Study algorithm configuration
├── Views/
│   ├── ContentView.swift       # Root navigation container
│   ├── DeckListView.swift      # Deck management interface
│   ├── DeckDetailView.swift    # Individual deck management
│   ├── DeckCreationView.swift  # New deck creation
│   ├── StudyView.swift         # Main study interface
│   ├── StudyCardView.swift     # Individual card presentation
│   └── BulkImportView.swift    # Bulk card import
├── ViewModels/
│   ├── StudyViewModel.swift    # Study session logic
│   ├── DeckListViewModel.swift # Deck list management
│   ├── DeckDetailViewModel.swift # Deck detail operations
│   └── BulkImportViewModel.swift # Import processing
├── Components/
│   ├── ProgressBarView.swift   # Progress visualization
│   └── SectionCompleteView.swift # Section completion UI
└── Utilities/
    ├── BulkImportParser.swift  # Text parsing logic
    └── Color+Hex.swift         # Color utility extensions
```

### Data Models

The application uses two primary SwiftData models:

**Deck Model**
- Unique identifier and metadata management
- Cascading deletion relationship with cards
- Computed progress properties (mastered/remaining/total counts)

**Card Model**
- Front and back content storage
- Mastery state tracking
- Creation timestamp for deterministic ordering
- Bidirectional deck relationship

### Study Algorithm Implementation

#### Sectioning Strategy
Cards are partitioned into sections of 10 based on creation order, ensuring consistent and predictable study sessions. The algorithm automatically resumes at the first section containing unmastered cards.

#### Queue Management
The study system uses a FIFO queue approach where the current card is always `queue.first`. Swipe actions mutate the queue through removal and strategic reinsertion rather than index advancement.

#### Mode-Specific Logic

**Standard Mode**
- Right swipe: Immediate mastery and removal from queue
- Left swipe: Reinsertion at position `min(2, queue.count)`

**Long-term Memory Mode**
- Maintains ephemeral recall count dictionary
- First correct recall: Increment count, reinsert at position `min(3, queue.count)`
- Second correct recall: Mark as mastered and remove
- Incorrect recall: Reset count to zero, reinsert at position `min(2, queue.count)`

## Development Process

### Design Philosophy
The development followed a specification-driven approach with comprehensive upfront design documentation. The architecture prioritizes simplicity, maintainability, and user experience over feature complexity.

### Testing Strategy
The project maintains high test coverage with 29 unit tests covering:
- Model behavior and computed properties
- Study algorithm correctness across both modes
- State management and session progression
- Edge cases and boundary conditions
- SwiftData persistence operations

### Build Configuration
Uses XcodeGen (`project.yml`) for project file generation, enabling:
- Reproducible build configurations
- Team collaboration without merge conflicts
- Simplified CI/CD integration
- Manual code signing for sideloading distribution

## Technical Considerations

### Performance Optimization
- Efficient SwiftData queries with proper indexing
- Minimal view updates through @Observable ViewModels
- Optimized animations with spring physics
- Memory-efficient sectioning for large decks

### Data Integrity
- UUID-based unique identifiers prevent SwiftData ID conflicts
- Explicit relationship inverse configurations prevent orphaned data
- Atomic save operations with error handling
- Deterministic timestamp-based ordering

### User Experience
- Responsive gesture recognition with configurable thresholds
- Smooth state transitions between study phases
- Comprehensive progress visualization
- Intuitive navigation patterns following iOS conventions

## Distribution

The application is configured for IPA sideloading distribution with manual code signing disabled by default. This approach eliminates App Store dependencies while maintaining full functionality for personal and educational use.

## Future Considerations

The current implementation intentionally excludes features that could complicate the core experience:
- Cloud synchronization or user accounts
- Complex spaced repetition scheduling systems
- Rich media support (images, audio)
- Social features or sharing capabilities
- Export functionality or cross-platform sync

These design decisions maintain focus on the core learning experience while keeping the codebase maintainable and the user experience straightforward.