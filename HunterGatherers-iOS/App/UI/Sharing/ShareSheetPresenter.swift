import SwiftUI

struct ShareableURL: Identifiable {
    let id = UUID()
    let url: URL
}

extension View {
    func presentShareSheet(item: Binding<ShareableURL?>) -> some View {
        modifier(ShareSheetPresenter(item: item))
    }
}

private struct ShareSheetPresenter: ViewModifier {
    @Binding var item: ShareableURL?

    func body(content: Content) -> some View {
        #if canImport(UIKit)
        content.sheet(item: $item) { item in
            ActivityView(items: [item.url])
        }
        #elseif canImport(AppKit)
        content.background(MacSharePickerPresenter(item: $item))
        #else
        content
        #endif
    }
}

#if canImport(UIKit)
import UIKit

private struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
#endif

#if canImport(AppKit)
import AppKit

private struct MacSharePickerPresenter: NSViewRepresentable {
    @Binding var item: ShareableURL?

    func makeNSView(context: Context) -> NSView {
        NSView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        guard let item else { return }

        DispatchQueue.main.async {
            let picker = NSSharingServicePicker(items: [item.url])
            picker.show(relativeTo: nsView.bounds, of: nsView, preferredEdge: .minY)
            self.item = nil
        }
    }
}
#endif
