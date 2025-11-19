import Relux

// namespaceS
extension UI { enum Navigation {} }

extension UI.Navigation {
    enum ModalPage: Relux.Navigation.ModalCodableComponent {
        case debugMenu
    }
}
