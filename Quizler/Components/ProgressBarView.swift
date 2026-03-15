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
