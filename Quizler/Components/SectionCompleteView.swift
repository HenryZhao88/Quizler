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
