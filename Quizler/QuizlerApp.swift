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
