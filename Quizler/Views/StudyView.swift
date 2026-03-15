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
                    Text("\(vm.currentSectionMasteredCount) / \(vm.currentSectionTotalCount)")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("Deck: \(vm.deckMasteredCount) / \(vm.deckTotalCount)")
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
