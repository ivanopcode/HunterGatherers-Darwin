import SwiftUI

public struct ActionLogView: View {
    public let logs: [LogEntry]
    
    public init(logs: [LogEntry]) {
        self.logs = logs
    }

    @State private var isPinnedToTop: Bool = true
    
    private enum ScrollAnchor {
        static let top = "ActionLogView.scroll.top"
    }
    
    private struct ScrollOffsetPreferenceKey: PreferenceKey {
        static var defaultValue: CGFloat { 0 }
        
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
            value = nextValue()
        }
    }
    
    public var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                GeometryReader { geometry in
                    Color.clear
                        .preference(
                            key: ScrollOffsetPreferenceKey.self,
                            value: geometry.frame(in: .named("ActionLogView.scroll")).minY
                        )
                }
                .frame(height: 0)
                .id(ScrollAnchor.top)
                
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(logs.reversed()) { log in
                        LogEntryRow(log: log)
                            .id(log.id)
                    }
                }
                .padding(12)
            }
            .coordinateSpace(name: "ActionLogView.scroll")
            .background(.ultraThinMaterial)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
            .onPreferenceChange(ScrollOffsetPreferenceKey.self) { offset in
                isPinnedToTop = offset >= -1
            }
            .onChange(of: logs.last?.id) { _ in
                guard isPinnedToTop else { return }
                proxy.scrollTo(ScrollAnchor.top, anchor: .top)
            }
        }
    }
}

struct LogEntryRow: View {
    let log: LogEntry
    @State private var isExpanded: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top, spacing: 8) {
                // Icon
                Image(systemName: log.category.iconName)
                    .foregroundColor(log.accentColor)
                    .frame(width: 20, height: 20)
                
                VStack(alignment: .leading, spacing: 2) {
                    // Header
                    HStack {
                        Text(log.message)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        Text(log.timestamp, style: .time)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    
                    // Optional Detail
                    if let detail = log.detail {
                        if isExpanded {
                            Text(detail)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        } else {
                            Text(detail)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            }
        }
        .padding(8)
        .background(Color.black.opacity(0.05))
        .cornerRadius(8)
        .onTapGesture {
            withAnimation {
                isExpanded.toggle()
            }
        }
    }
}
