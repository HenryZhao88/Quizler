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
