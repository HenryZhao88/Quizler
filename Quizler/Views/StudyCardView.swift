import SwiftUI

struct StudyCardView: View {
    let card: Card
    let isFlipped: Bool
    let onTap: () -> Void
    let onSwipeRight: () -> Void
    let onSwipeLeft: () -> Void

    private let swipeAnimationDuration: TimeInterval = 0.25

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
            withAnimation(.easeOut(duration: swipeAnimationDuration)) {
                dragOffset = CGSize(width: 500, height: 0)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + swipeAnimationDuration) {
                dragOffset = .zero
                onSwipeRight()
            }
        } else if translation.width < -threshold {
            withAnimation(.easeOut(duration: swipeAnimationDuration)) {
                dragOffset = CGSize(width: -500, height: 0)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + swipeAnimationDuration) {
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
