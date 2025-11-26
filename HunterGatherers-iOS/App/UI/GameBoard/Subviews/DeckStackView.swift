import SwiftUI

struct DeckStackView: View {
    enum DeckType {
        case regular
        case menhir

        var color: Color {
            switch self {
            case .regular: return Color.blue
            case .menhir: return Color.purple
            }
        }

        var iconName: String {
            switch self {
            case .regular: return "square.stack.3d.down.right"
            case .menhir: return "triangle.fill"
            }
        }

        var title: String {
            switch self {
            case .regular: return "Regular"
            case .menhir: return "Menhir"
            }
        }
    }

    let type: DeckType
    let remaining: Int
    let total: Int
    let inHand: Int
    let isActive: Bool

    var body: some View {
        ZStack {
            // Depth layers
            ForEach(0..<3) { index in
                RoundedRectangle(cornerRadius: 12)
                    .fill(type.color.opacity(0.18))
                    .frame(height: 96)
                    .offset(x: CGFloat(index) * 2, y: CGFloat(index) * 2)
            }

            RoundedRectangle(cornerRadius: 12)
                .fill(
                    LinearGradient(
                        colors: [type.color.opacity(0.9), type.color.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(height: 96)
                .overlay(
                    VStack(spacing: 8) {
                        Label(type.title, systemImage: type.iconName)
                            .font(.caption.bold())
                            .foregroundColor(.white)
                        Text("\(remaining) / \(total)")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                            .shadow(radius: 4)
                        Text(inHand > 0 ? "\(remaining) remaining · \(inHand) in hand"
                                         : "\(remaining) remaining")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.9))
                    }
                    .padding(.vertical, 12)
                )
                .overlay(alignment: .topTrailing) {
                    if !isActive {
                        Image(systemName: "lock.fill")
                            .font(.title3)
                            .foregroundColor(.white.opacity(0.85))
                            .padding(10)
                    }
                }
        }
        .opacity(isActive ? 1.0 : 0.6)
        .saturation(isActive ? 1 : 0)
        .scaleEffect(isActive ? 1.05 : 1.0)
        .shadow(color: isActive ? type.color.opacity(0.35) : .clear, radius: 10, y: 4)
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: isActive)
    }
}
