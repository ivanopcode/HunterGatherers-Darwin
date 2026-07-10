#if os(macOS)
import SwiftUI
import AppKit

extension UI.GameBoard {
    /// A compact, translucent, draggable HUD panel for macOS — the native replacement for the iOS
    /// bottom sheet. It pins to a corner of the board and never covers the play area; the top grip
    /// bar repositions it via drag, and the chevron (or an external fold action driven through the
    /// `collapsed` binding) collapses it down to just that bar.
    struct MacFloatingHUD<Content: View>: View {
        @Binding var collapsed: Bool
        @ViewBuilder let content: () -> Content

        @State private var offset: CGSize = .zero
        @GestureState private var dragTranslation: CGSize = .zero

        private let panelWidth: CGFloat = 320
        private let maxContentHeight: CGFloat = 460

        var body: some View {
            VStack(spacing: 0) {
                gripBar
                if !collapsed {
                    Divider().opacity(0.4)
                    content()
                        .frame(maxHeight: maxContentHeight)
                }
            }
            .frame(width: panelWidth)
            // Solid (not material/blur) adaptive fill: a live-blur background smears and trails when
            // moved via `.offset` during a drag. A solid fill + compositingGroup flatten the panel so
            // it (and its shadow) translate as one stable layer with no artifacts.
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(nsColor: .windowBackgroundColor).opacity(0.94))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .compositingGroup()
            .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
            .offset(x: offset.width + dragTranslation.width, y: offset.height + dragTranslation.height)
            .animation(.easeInOut(duration: 0.2), value: collapsed)
        }

        /// Draggable top bar: a centered grip glyph plus a collapse/expand chevron.
        private var gripBar: some View {
            ZStack {
                Image(systemName: "line.3.horizontal")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack {
                    Spacer()
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { collapsed.toggle() }
                    } label: {
                        Image(systemName: collapsed ? "chevron.down" : "chevron.up")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(4)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(collapsed ? "Expand" : "Collapse")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .updating($dragTranslation) { value, state, _ in state = value.translation }
                    .onEnded { value in
                        offset.width += value.translation.width
                        offset.height += value.translation.height
                    }
            )
        }
    }
}
#endif
