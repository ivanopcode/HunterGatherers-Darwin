import Foundation
import HunterGatherersCore

public struct MeeplePlacementOptions: Sendable {
    public let tileCoordinate: Coordinate
    public let meepleTargets: [MeepleTarget]
    public let hutTargets: [MeepleTarget]
    public let shamanTargets: [ShamanTarget]
    public let inventory: PlayerInventory

    public init(
        tileCoordinate: Coordinate,
        meepleTargets: [MeepleTarget],
        hutTargets: [MeepleTarget],
        shamanTargets: [ShamanTarget],
        inventory: PlayerInventory
    ) {
        self.tileCoordinate = tileCoordinate
        self.meepleTargets = meepleTargets
        self.hutTargets = hutTargets
        self.shamanTargets = shamanTargets
        self.inventory = inventory
    }

    public var hasActions: Bool {
        (!meepleTargets.isEmpty && inventory.meepleCount > 0) ||
        (!hutTargets.isEmpty && inventory.hutCount > 0) ||
        !shamanTargets.isEmpty
    }
}

public struct MeepleTarget: Identifiable, Sendable {
    public let id: FeatureID
    public let featureType: FeatureType
    public let pose: MeeplePose?

    public init(featureID: FeatureID, featureType: FeatureType, pose: MeeplePose?) {
        self.id = featureID
        self.featureType = featureType
        self.pose = pose
    }
}

public struct ShamanTarget: Identifiable, Sendable {
    public let featureID: FeatureID
    public let occupantIndex: Int
    public let player: PlayerColor
    public let piece: Piece

    public init(featureID: FeatureID, occupantIndex: Int, player: PlayerColor, piece: Piece) {
        self.featureID = featureID
        self.occupantIndex = occupantIndex
        self.player = player
        self.piece = piece
    }

    public var id: String {
        "\(featureID.rawValue)-\(occupantIndex)-\(player.rawValue)-\(piece.description)"
    }
}

public struct MeepleHighlights: Sendable {
    public struct AnchorHighlight: Identifiable, Sendable {
        public enum Kind: Sendable {
            case meeple(MeeplePose)
            case hut
        }

        public let featureID: FeatureID
        public let featureType: FeatureType
        public let connectionID: Int
        public let anchor: VisualAnchor
        /// Snapshot value captured when highlights are built.
        /// Keeps menu badge styling consistent even if topology updates in a later reducer tick.
        public let isOpen: Bool
        public let kind: Kind

        public var id: String {
            switch kind {
            case .hut:
                return "hut-\(featureID.rawValue)-\(connectionID)"
            case let .meeple(pose):
                return "meeple-\(featureID.rawValue)-\(pose.rawValue)-\(connectionID)"
            }
        }

        public init(
            connectionID: Int,
            featureID: FeatureID,
            featureType: FeatureType,
            anchor: VisualAnchor,
            isOpen: Bool,
            kind: Kind
        ) {
            self.connectionID = connectionID
            self.featureID = featureID
            self.featureType = featureType
            self.anchor = anchor
            self.isOpen = isOpen
            self.kind = kind
        }
    }

    public let tileCoordinate: Coordinate
    public let anchors: [AnchorHighlight]

    public init(tileCoordinate: Coordinate, anchors: [AnchorHighlight]) {
        self.tileCoordinate = tileCoordinate
        self.anchors = anchors
    }

    public static let empty = MeepleHighlights(tileCoordinate: .init(x: 0, y: 0), anchors: [])
}

private extension Piece {
    var description: String {
        switch self {
        case let .tribeMember(pose):
            return "tribe_\(pose.rawValue)"
        case .hut:
            return "hut"
        }
    }
}
