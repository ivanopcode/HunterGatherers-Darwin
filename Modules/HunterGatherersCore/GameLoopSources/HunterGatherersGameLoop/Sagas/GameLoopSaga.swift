import Foundation
import Relux
import HunterGatherersCore

public actor GameLoopSaga: Relux.Saga {
    private var definitions: [TileDefinition.ID: TileDefinition] = [:]
    private var deck: TileDeckSet = .init(startTileID: "", regularDeck: [], menhirDeck: [])
    private var board: BoardSnapshot = .init()
    private var activePlayerIndex: Int = 0
    private var currentTile: TileDefinition?
    private var currentRotation: Rotation = .degrees0
    private var scoredFeatures: Set<FeatureID> = []
    private var playerCount: Int = 1
    private var players: [Player] = []
    private var pendingClosedFeatures: [FeatureID] = []
    private var currentMeepleOptions: MeeplePlacementOptions?
    private var currentMeepleHighlights: MeepleHighlights?
    private var lastPlacedTile: BoardTile?
    private var isBonusTurn: Bool = false
    private var menhirBonusPending: Bool = false
    private var lastMovesHighlights: LastMovesHighlights = .empty
    private var lastMovesSeq: Int = 0
    private var lastMovesGroupID: Int = 0
    private var currentTurnMoveGroupID: Int?
    private var pendingMenhirMoveGroupID: Int?
    private var totalRegularCount: Int = 0
    private var totalMenhirCount: Int = 0
    private var placedRegularCount: Int = 0
    private var shouldFinalizeAfterMeeple: Bool = false

    private let placementValidator: PlacementValidator
    private let topologyManager: TopologyManager
    private let scorer: FeatureScorer
    private let menhirResolver: MenhirActionResolver
    private let finalScorer: FinalScorer

    private var _injectedDispatcher: Relux.Dispatcher?

    public func injectDispatcher(_ dispatcher: Relux.Dispatcher) {
        self._injectedDispatcher = dispatcher
    }

    public var dispatcher: Relux.Dispatcher {
        get async {
            if let d = _injectedDispatcher { return d }
            return await Relux.shared.dispatcher
        }
    }

    public init(
        placementValidator: PlacementValidator = .init(),
        topologyManager: TopologyManager = .init(),
        scorer: FeatureScorer = .init(),
        menhirResolver: MenhirActionResolver = .init(),
        finalScorer: FinalScorer = .init()
    ) {
        self.placementValidator = placementValidator
        self.topologyManager = topologyManager
        self.scorer = scorer
        self.menhirResolver = menhirResolver
        self.finalScorer = finalScorer
    }

    public func apply(_ effect: any Relux.Effect) async {
        guard let effect = effect as? GameEffect else { return }
        switch effect {
        case let .startGame(setup):
            await startGame(setup)
        case .drawTile:
            await drawNextTile()
        case let .setDraftRotation(rotation):
            await setDraftRotation(rotation)
        case let .placeTile(request):
            await placeTile(request)
        case let .placeMeeple(request):
            await placeMeeple(request)
        case let .placeHut(request):
            await placeHut(request)
        case .passMeepleAction:
            await resolveMeeplePhase()
        case let .returnMeeple(target):
            await returnMeeple(target)
#if DEBUG
        case let .debugForceBonus(tile, isBonus):
            currentTile = tile
            isBonusTurn = isBonus
            let deckState = currentDeckState()
            await actions {
                GameAction.setDeckState(deckState)
            }
#endif
        }
    }

    private func startGame(_ setup: GameSetup) async {
        board = .init()
        scoredFeatures.removeAll()
        pendingClosedFeatures.removeAll()
        currentMeepleOptions = nil
        currentMeepleHighlights = nil
        lastPlacedTile = nil
        isBonusTurn = false
        menhirBonusPending = false
        lastMovesHighlights = .empty
        lastMovesSeq = 0
        lastMovesGroupID = 0
        currentTurnMoveGroupID = nil
        pendingMenhirMoveGroupID = nil
        placedRegularCount = 0
        shouldFinalizeAfterMeeple = false
        let deduplicated = deduplicateDefinitions(setup.tileDefinitions)
        definitions = deduplicated.lookup
        deck = setup.decks
        totalRegularCount = deck.regularDeck.count
        totalMenhirCount = deck.menhirDeck.count
        activePlayerIndex = 0
        players = setup.players
        playerCount = max(1, players.count)
        currentRotation = .degrees0
        await topologyManager.reset()

        if !deduplicated.duplicates.isEmpty {
            let list = deduplicated.duplicates.joined(separator: ", ")
            await actions {
                GameAction.log(.init(category: .system, message: "Duplicate tile IDs detected", detail: list))
            }
        }

        if let startDefinition = definitions[deck.startTileID] {
            let startInstance = TileInstance(
                definitionID: startDefinition.id,
                coordinate: setup.startCoordinate,
                rotation: .degrees0
            )
            let startBoardTile = BoardTile(instance: startInstance, definition: startDefinition)
            let snapshot = await topologyManager.integrate(tile: startBoardTile, board: board)
            board.place(startBoardTile)
            let boardCopy = board
            await actions {
                GameAction.updateBoard(boardCopy)
                GameAction.updateTopology(snapshot)
            }
        } else {
            let startTileID = deck.startTileID
            await actions {
                GameAction.log(.init(category: .system, message: "Start tile not found", detail: startTileID))
            }
        }

        let initialDeckState = currentDeckState()
        let activeIndex = activePlayerIndex
        await actions {
            GameAction.setPlayers(setup.players)
            GameAction.setActivePlayerIndex(activeIndex)
            GameAction.setPhase(.draft)
            GameAction.setDeckState(initialDeckState)
            GameAction.setLastMovesHighlights(.empty)
        }

        await drawNextTile()
    }

    private func drawNextTile() async {
        let totalAttempts = isBonusTurn ? deck.menhirDeck.count : (deck.regularDeck.count + deck.menhirDeck.count)
        var remainingAttempts = totalAttempts
        while remainingAttempts > 0 {
            guard let candidate = popNextTile() else {
                break
            }

            if placementValidator.hasAnyLegalPlacement(definition: candidate, on: board) {
                currentTile = candidate
                currentRotation = .degrees0
                let deckState = currentDeckState()
                await actions {
                    GameAction.setCurrentTile(candidate)
                    GameAction.setDeckState(deckState)
                    GameAction.setPhase(.placement)
                    GameAction.setDraftRotation(.degrees0)
                    GameAction.setPlacementMessage(nil)
                }
                return
            } else {
                // No legal placement: requeue the tile to the bottom of its deck and try next.
                requeue(tile: candidate)
                remainingAttempts -= 1
            }
        }
        if isBonusTurn {
            await actions {
                GameAction.setPlacementMessage("No legal Menhir placements. Bonus turn forfeited.")
                GameAction.setBonusStatus(nil)
            }
            isBonusTurn = false
            menhirBonusPending = false
            pendingMenhirMoveGroupID = nil
            await advanceTurn()
        } else {
            await actions { GameAction.setPlacementMessage("No legal moves remain. Ending game.") }
            await startFinalScoring()
        }
    }

    private func setDraftRotation(_ rotation: Rotation) async {
        guard currentTile != nil else { return }
        currentRotation = rotation
        await actions {
            GameAction.setDraftRotation(rotation)
        }
    }

    private func placeTile(_ request: TilePlacementRequest) async {
        guard let definition = currentTile else {
            await actions {
                GameAction.setPlacementMessage("Draw a tile before placing.")
            }
            return
        }

        let isBonus = currentDeckState().isBonusTurn
        if isBonus && definition.deck != .menhir {
            await actions { GameAction.setPlacementMessage("Cannot play a regular tile during a bonus turn.") }
            return
        }
        if !isBonus && definition.deck == .menhir {
            await actions { GameAction.setPlacementMessage("Cannot play a Menhir tile during a regular turn.") }
            return
        }

        let validation = placementValidator.validate(
            definition: definition,
            at: request.coordinate,
            rotation: request.rotation,
            on: board
        )

        guard validation.isValid else {
            let text = placementMessage(for: validation.errors)
            await actions {
                GameAction.setPlacementMessage(text)
            }
            return
        }

        let rotation = request.rotation

        let instance = TileInstance(
            definitionID: definition.id,
            coordinate: request.coordinate,
            rotation: rotation
        )
        let boardTile = BoardTile(instance: instance, definition: definition)
        await logSlotNotation(for: boardTile)
        let topologySnapshot = await topologyManager.integrate(tile: boardTile, board: board)
        board.place(boardTile)

        if players.indices.contains(activePlayerIndex) {
            let player = players[activePlayerIndex].id
            let kind: LastMoveHighlightKind = definition.deck == .menhir ? .menhir : .regular
            let groupID: Int
            switch kind {
            case .regular:
                lastMovesGroupID += 1
                groupID = lastMovesGroupID
                currentTurnMoveGroupID = groupID
            case .menhir:
                if let pending = pendingMenhirMoveGroupID {
                    groupID = pending
                } else {
                    lastMovesGroupID += 1
                    groupID = lastMovesGroupID
                    currentTurnMoveGroupID = groupID
                }
            }

            lastMovesSeq += 1
            let highlight = LastMoveTileHighlight(
                player: player,
                coordinate: request.coordinate,
                kind: kind,
                moveGroupID: groupID,
                seq: lastMovesSeq
            )

            var highlights = lastMovesHighlights.byPlayer[player, default: []]
            switch kind {
            case .regular:
                highlights = [highlight]
            case .menhir:
                highlights = highlights.filter { $0.moveGroupID == groupID }
                highlights.append(highlight)
                if highlights.count > 2 { highlights = Array(highlights.suffix(2)) }
                pendingMenhirMoveGroupID = nil
            }

            lastMovesHighlights.byPlayer[player] = highlights
            lastMovesHighlights.latestMoveGroupID = max(lastMovesHighlights.latestMoveGroupID, groupID)
        }
        
        // Log placement for user HUD
        if players.indices.contains(activePlayerIndex) {
            let player = players[activePlayerIndex]
            let detail = "Rotation: \(rotation.angle)°"
            let playerName = player.id.rawValue.capitalized
            await actions {
                GameAction.log(.init(
                    category: .placement,
                    message: "\(playerName) placed tile \(definition.id)",
                    detail: detail,
                    relatedPlayer: player.id
                ))
            }
        }

        currentTile = nil
        currentRotation = .degrees0

        let boardCopy = board
        let highlightsSnapshot = lastMovesHighlights
        await actions {
            GameAction.updateBoard(boardCopy)
            GameAction.updateTopology(topologySnapshot)
            GameAction.setCurrentTile(nil)
            GameAction.setDraftRotation(.degrees0)
            GameAction.setPlacementMessage(nil)
            GameAction.setLastMovesHighlights(highlightsSnapshot)
        }

        pendingClosedFeatures = topologySnapshot.features.values
            .filter { $0.openConnectors == 0 && !scoredFeatures.contains($0.id) }
            .map(\.id)
        lastPlacedTile = boardTile
        if definition.deck == .regular {
            placedRegularCount += 1
            if placedRegularCount >= totalRegularCount {
                // Last regular tile has been placed; finish after meeple/scoring for this turn.
                shouldFinalizeAfterMeeple = true
            }
        }
        await resolveImmediateActions(tile: boardTile, topology: topologySnapshot)
        await prepareMeeplePhase(tile: boardTile, topology: topologySnapshot)
    }

    private func advanceTurn() async {
        if menhirBonusPending {
            // Enter bonus mode without rotating the active player.
            isBonusTurn = true
        } else if isBonusTurn {
            // Bonus turn just finished; rotate to next player.
            isBonusTurn = false
            activePlayerIndex = (activePlayerIndex + 1) % playerCount
        } else {
            activePlayerIndex = (activePlayerIndex + 1) % playerCount
        }
        let index = activePlayerIndex
        lastPlacedTile = nil
        currentMeepleOptions = nil
        let deckState = currentDeckState()
        await actions {
            GameAction.setActivePlayerIndex(index)
            GameAction.setPhase(.draft)
            GameAction.setDeckState(deckState)
            GameAction.setBonusStatus(nil)
        }
        await drawNextTile()
    }

    private func popNextTile() -> TileDefinition? {
        if menhirBonusPending {
            menhirBonusPending = false
            isBonusTurn = true
        }

        if isBonusTurn {
            guard !deck.menhirDeck.isEmpty else { return nil }
            let menhirID = deck.menhirDeck.removeFirst()
            return definitions[menhirID]
        }

        guard !deck.regularDeck.isEmpty else { return nil }
        let nextID = deck.regularDeck.removeFirst()
        return definitions[nextID]
    }

    private func requeue(tile: TileDefinition) {
        switch tile.deck {
        case .menhir:
            deck.menhirDeck.append(tile.id)
        case .regular, .start:
            deck.regularDeck.append(tile.id)
        }
    }

    private func currentDeckState() -> DeckState {
        DeckState(
            regularDeckCount: deck.regularDeck.count,
            menhirDeckCount: deck.menhirDeck.count,
            regularTotalCount: totalRegularCount,
            menhirTotalCount: totalMenhirCount,
            isBonusTurn: isBonusTurn || menhirBonusPending
        )
    }

    // MARK: - Debug helpers

    private func logSlotNotation(for tile: BoardTile) async {
#if DEBUG
        let rotation = tile.instance.rotation
        let connectionLines = tile.definition.connections.map { connection -> String in
            let slots = resolveSlots(connection, rotation: rotation).sorted { $0.rawValue < $1.rawValue }
            let slotList = slots.map(slotKeyword).joined(separator: ", ")
            return "[\(connection.id)] \(connection.featureType): \(slotList)"
        }.joined(separator: " | ")

        let message = "[Tile] \(tile.definition.id) @ \(tile.instance.coordinate) rot=\(rotation.angle)° -> \(connectionLines)"
        await actions {
            GameAction.log(.init(category: .system, message: "Debug Slot Info", detail: message))
        }
#endif
    }

    private func resolveSlots(_ connection: TileConnection, rotation: Rotation) -> [EdgeSlot] {
        let base = connection.slots.isEmpty
            ? connection.cardinalDirections.compactMap { $0.centerSlot }
            : connection.slots
        return base.map { $0.rotated(by: rotation) }
    }

    private func slotKeyword(_ slot: EdgeSlot) -> String {
        switch slot {
        case .nLeft: return "N_LEFT"
        case .nCenter: return "N_CENTER"
        case .nRight: return "N_RIGHT"
        case .eLeft: return "E_LEFT"
        case .eCenter: return "E_CENTER"
        case .eRight: return "E_RIGHT"
        case .sLeft: return "S_LEFT"
        case .sCenter: return "S_CENTER"
        case .sRight: return "S_RIGHT"
        case .wLeft: return "W_LEFT"
        case .wCenter: return "W_CENTER"
        case .wRight: return "W_RIGHT"
        }
    }

    private func prepareMeeplePhase(tile: BoardTile, topology: TopologySnapshot) async {
        let inventory = players.indices.contains(activePlayerIndex)
            ? players[activePlayerIndex].inventory
            : players.first?.inventory ?? PlayerInventory()
        let options = buildMeeplePlacementOptions(tile: tile, topology: topology, inventory: inventory)
        let highlights = buildMeepleHighlights(tile: tile, topology: topology, options: options)
        currentMeepleOptions = options
        currentMeepleHighlights = highlights.anchors.isEmpty ? nil : highlights

        guard options.hasActions else {
            currentMeepleHighlights = nil
            await actions {
                GameAction.setMeepleOptions(nil)
                GameAction.setMeepleHighlights(.empty)
            }
            await resolveMeeplePhase()
            return
        }

        await actions {
            GameAction.setMeepleOptions(options)
            GameAction.setMeepleHighlights(highlights)
            GameAction.setPhase(.meepleAction)
        }
    }

    private func resolveMeeplePhase() async {
        currentMeepleOptions = nil
        currentMeepleHighlights = nil
        await actions {
            GameAction.setMeepleOptions(nil)
            GameAction.setMeepleHighlights(.empty)
            GameAction.setPlacementMessage(nil)
            GameAction.setPhase(.scoring)
        }
        await scorePendingFeatures()
        
        if menhirBonusPending {
            await advanceTurn()
            return
        }

        if shouldFinalizeAfterMeeple {
            shouldFinalizeAfterMeeple = false
            await startFinalScoring()
        } else {
            await advanceTurn()
        }
    }

    private func scorePendingFeatures() async {
        guard !pendingClosedFeatures.isEmpty else { return }
        let topologySnapshot = await topologyManager.snapshot()
        var scoredNow: Set<FeatureID> = []
        var inventoryChanged = false
        var latestTopologySnapshot: TopologySnapshot?
        var menhirTriggered = false

        for featureID in pendingClosedFeatures {
            guard let feature = topologySnapshot.features[featureID] else { continue }

            // Menhir Bonus Check: Triggers on completion, regardless of occupancy
            if feature.type == .forest && feature.hasMenhir {
                menhirTriggered = true
            }

            // Scoring Check: Requires occupancy (majority)
            if let outcome = scorer.score(feature: feature, topology: topologySnapshot) {
                scoredNow.insert(feature.id)
                for assignment in outcome.assignments {
                    if let idx = players.firstIndex(where: { $0.id == assignment.player }) {
                        players[idx].score += assignment.points
                    }
                    await actions {
                        GameAction.applyScore(player: assignment.player, delta: assignment.points)
                    }
                }
                let event = ScoreEvent(
                    featureID: outcome.featureID,
                    featureType: outcome.featureType,
                    totalPoints: outcome.totalPoints,
                    winners: outcome.winners
                )
                await actions {
                    GameAction.didScoreFeature(event)
                    GameAction.log(.init(
                        category: .scoring,
                        message: "Scored \(outcome.totalPoints) on \(outcome.featureType)",
                        detail: "Winners: \(outcome.winners.map { $0.rawValue }.joined(separator: ", "))"
                    ))
                }

                if outcome.shouldReturnMeeples {
                    let returnableMeeples = feature.occupants.filter { occupant in
                        if case .tribeMember = occupant.piece { return true }
                        return false
                    }
                    if !returnableMeeples.isEmpty {
                        for occupant in returnableMeeples {
                            guard let idx = players.firstIndex(where: { $0.id == occupant.player }) else { continue }
                            players[idx].inventory.meepleCount += 1
                            inventoryChanged = true
                        }
                        latestTopologySnapshot = await topologyManager.clearTribeMembers(feature: feature.id)
                    }
                }
                
                // Show info message only if we participated in the scoring but didn't get a Menhir
                if feature.type == .forest && !feature.hasMenhir {
                    await actions {
                        GameAction.setPlacementMessage("Forest completed. No Menhir present.")
                    }
                    Task { [weak self] in
                        try? await Task.sleep(nanoseconds: 3_000_000_000)
                        await self?.actions {
                            GameAction.setPlacementMessage(nil)
                        }
                    }
                }
            }
        }

        pendingClosedFeatures.removeAll()

        if let snapshot = latestTopologySnapshot {
            await actions {
                GameAction.updateTopology(snapshot)
            }
        }

        if inventoryChanged {
            let updatedPlayers = players
            await actions {
                GameAction.setPlayers(updatedPlayers)
            }
        }

        if !scoredNow.isEmpty {
            scoredFeatures.formUnion(scoredNow)
            let scoredBatch = scoredNow
            await actions {
                GameAction.markFeaturesScored(scoredBatch)
            }
        }

        await handleMenhirBonus(triggered: menhirTriggered)
    }

    private func placeMeeple(_ request: MeeplePlacementRequest) async {
        guard let options = currentMeepleOptions else {
            await actions { GameAction.setPlacementMessage("No meeple action pending.") }
            return
        }

        // Ensure we are placing on the tile that was just placed in this turn.
        guard let lastPlaced = lastPlacedTile, lastPlaced.instance.coordinate == request.coordinate else {
            await actions { GameAction.setPlacementMessage("Can only place meeple on the current tile.") }
            return
        }

        guard options.meepleTargets.contains(where: { $0.id == request.featureID && $0.pose == request.pose }) else {
            await actions { GameAction.setPlacementMessage("Cannot place on that feature.") }
            return
        }

        guard options.tileCoordinate == request.coordinate else {
            await actions { GameAction.setPlacementMessage("Meeple must be placed on the current tile.") }
            return
        }

        guard let highlights = currentMeepleHighlights,
              highlights.anchors.first(where: {
                  guard $0.connectionID == request.connectionID, $0.featureID == request.featureID else { return false }
                  if case let .meeple(pose) = $0.kind, pose == request.pose { return true }
                  return false
              }) != nil else {
            await actions { GameAction.setPlacementMessage("Invalid meeple anchor.") }
            return
        }

        guard players.indices.contains(activePlayerIndex) else { return }
        guard players[activePlayerIndex].inventory.meepleCount > 0 else {
            await actions { GameAction.setPlacementMessage("No meeples remaining.") }
            return
        }

        let placement = PiecePlacement(coordinate: request.coordinate, connectionID: request.connectionID)
        let occupant = PieceOccupant(player: players[activePlayerIndex].id, piece: .tribeMember(request.pose), placement: placement)
        let snapshot = await topologyManager.occupy(feature: request.featureID, with: occupant)
        players[activePlayerIndex].inventory.meepleCount -= 1

        let updatedPlayers = players
        let player = players[activePlayerIndex]
        let playerName = player.id.rawValue.capitalized
        await actions {
            GameAction.setPlayers(updatedPlayers)
            GameAction.updateTopology(snapshot)
            GameAction.setPlacementMessage(nil)
            GameAction.log(.init(
                category: .meeple,
                message: "\(playerName) placed Meeple",
                detail: "On feature \(request.featureID)",
                relatedPlayer: player.id
            ))
        }

        await resolveMeeplePhase()
    }

    private func placeHut(_ request: HutPlacementRequest) async {
        guard let options = currentMeepleOptions else {
            await actions { GameAction.setPlacementMessage("No meeple action pending.") }
            return
        }

        // Ensure we are placing on the tile that was just placed in this turn.
        guard let lastPlaced = lastPlacedTile, lastPlaced.instance.coordinate == request.coordinate else {
            await actions { GameAction.setPlacementMessage("Can only place hut on the current tile.") }
            return
        }

        guard options.hutTargets.contains(where: { $0.id == request.featureID }) else {
            await actions { GameAction.setPlacementMessage("Cannot place a hut there.") }
            return
        }

        guard options.tileCoordinate == request.coordinate else {
            await actions { GameAction.setPlacementMessage("Hut must be placed on the current tile.") }
            return
        }

        guard let highlights = currentMeepleHighlights,
              highlights.anchors.contains(where: {
                  guard $0.connectionID == request.connectionID, $0.featureID == request.featureID else { return false }
                  if case .hut = $0.kind { return true }
                  return false
              }) else {
            await actions { GameAction.setPlacementMessage("Invalid hut anchor.") }
            return
        }

        guard players.indices.contains(activePlayerIndex) else { return }
        guard players[activePlayerIndex].inventory.hutCount > 0 else {
            await actions { GameAction.setPlacementMessage("No huts remaining.") }
            return
        }

        let placement = PiecePlacement(coordinate: request.coordinate, connectionID: request.connectionID)
        let occupant = PieceOccupant(player: players[activePlayerIndex].id, piece: .hut, placement: placement)
        let snapshot = await topologyManager.occupy(feature: request.featureID, with: occupant)
        players[activePlayerIndex].inventory.hutCount -= 1

        let updatedPlayers = players
        let player = players[activePlayerIndex]
        let playerName = player.id.rawValue.capitalized
        await actions {
            GameAction.setPlayers(updatedPlayers)
            GameAction.updateTopology(snapshot)
            GameAction.setPlacementMessage(nil)
            GameAction.log(.init(
                category: .meeple,
                message: "\(playerName) placed Hut",
                detail: "On river system \(request.featureID)",
                relatedPlayer: player.id
            ))
        }

        await resolveMeeplePhase()
    }

    private func returnMeeple(_ target: ShamanTarget) async {
        guard let options = currentMeepleOptions else { return }
        guard options.shamanTargets.contains(where: { $0.id == target.id }) else { return }

        let snapshot = await topologyManager.removeOccupant(feature: target.featureID, at: target.occupantIndex)

        if players.indices.contains(activePlayerIndex) {
            switch target.piece {
            case .tribeMember:
                players[activePlayerIndex].inventory.meepleCount += 1
            case .hut:
                players[activePlayerIndex].inventory.hutCount += 1
            }
        }

        let updatedOptions = MeeplePlacementOptions(
            tileCoordinate: options.tileCoordinate,
            meepleTargets: options.meepleTargets,
            hutTargets: options.hutTargets,
            shamanTargets: options.shamanTargets.filter { $0.id != target.id },
            inventory: players.indices.contains(activePlayerIndex) ? players[activePlayerIndex].inventory : options.inventory
        )
        currentMeepleOptions = updatedOptions

        let updatedPlayers = players
        
        let player = players.indices.contains(activePlayerIndex) ? players[activePlayerIndex] : nil
        let targetPlayer = players.first(where: { $0.id == target.player })
        
        var logAction: GameAction?
        if let active = player, let returned = targetPlayer {
            let activeName = active.id.rawValue.capitalized
            let returnedName = returned.id.rawValue.capitalized
            logAction = .log(.init(
                category: .meeple,
                message: "\(activeName) returned Meeple",
                detail: "Returned \(returnedName)'s meeple from feature \(target.featureID)",
                relatedPlayer: active.id
            ))
        }
        
        await actions {
            GameAction.setPlayers(updatedPlayers)
            GameAction.updateTopology(snapshot)
            GameAction.setMeepleOptions(updatedOptions)
        }
        
        if let log = logAction {
            await actions { log }
        }
    }

    private func handleMenhirBonus(triggered: Bool) async {
        guard triggered, !(isBonusTurn || menhirBonusPending), !deck.menhirDeck.isEmpty else { return }
        isBonusTurn = true
        menhirBonusPending = true
        pendingMenhirMoveGroupID = currentTurnMoveGroupID
        let deckState = currentDeckState()
        await actions {
            GameAction.setDeckState(deckState)
            GameAction.setPlacementMessage("Bonus turn! Draw a Menhir tile.")
        }
        if let bonusPlayer = players.indices.contains(activePlayerIndex) ? players[activePlayerIndex].id : nil {
            await actions {
                GameAction.setBonusStatus(.init(player: bonusPlayer, reason: "Closed a menhir forest"))
            }
        }
    }

    private func resolveImmediateActions(tile: BoardTile, topology: TopologySnapshot) async {
        switch tile.definition.special {
        case .logboat:
            // score lakes in all river features on this tile
            let connectionMap = topology.tileFeatures[tile.instance.coordinate] ?? [:]
            let riverFeatures = connectionMap.values.compactMap { topology.features[$0] }.filter { $0.type.isRiver }
            let lakes = riverFeatures.reduce(into: 0) { $0 += $1.lakeCount }
            let result = menhirResolver.resolveLogboat(lakeCount: lakes)
            if result.points > 0, players.indices.contains(activePlayerIndex) {
                players[activePlayerIndex].score += result.points
                let player = players[activePlayerIndex].id
                await actions {
                    GameAction.applyScore(player: player, delta: result.points)
                    GameAction.log(.init(category: .scoring, message: "Logboat Bonus", detail: "+\(result.points) for \(player.rawValue)", relatedPlayer: player))
                }
            }
        case .huntingTrap:
            let connectionMap = topology.tileFeatures[tile.instance.coordinate] ?? [:]
            let grassFeatureIDs: Set<FeatureID> = Set(
                connectionMap.compactMap { _, featureID in
                    guard let feature = topology.features[featureID], feature.type == .grassland else { return nil }
                    return featureID
                }
            )

            var totalPoints = 0
            var scavenged: [AnimalType: Int] = [:]

            for featureID in grassFeatureIDs {
                let result = menhirResolver.resolveHuntingTrap(
                    center: tile.instance.coordinate,
                    board: board,
                    topology: topology,
                    targetFeatureID: featureID
                )
                totalPoints += result.points
                for (animal, count) in result.scavengedAnimals {
                    scavenged[animal, default: 0] += count
                }
            }

            if totalPoints > 0, players.indices.contains(activePlayerIndex) {
                players[activePlayerIndex].score += totalPoints
                let player = players[activePlayerIndex].id
                let points = totalPoints
                await actions {
                    GameAction.applyScore(player: player, delta: points)
                    GameAction.log(.init(category: .scoring, message: "Hunting Trap Bonus", detail: "+\(points) for \(player.rawValue)", relatedPlayer: player))
                }
            }
        case .shaman:
            // handled via shamanTargets in meeple phase
            break
        case .none, .wildfire, .pitTrap, .raft, .mushrooms:
            break
        }
    }

    private func startFinalScoring() async {
        await scorePendingFeatures()
        // Rotate to the next player so the end-of-game state reflects whose turn
        // would have been next if play continued (expected by tests/UI).
        activePlayerIndex = (activePlayerIndex + 1) % playerCount
        let finalActiveIndex = activePlayerIndex
        let topologySnapshot = await topologyManager.snapshot()
        let outcomes = finalScorer.score(topology: topologySnapshot)
        var updatedPlayers = players
        for outcome in outcomes {
            for assignment in outcome.assignments {
                if let idx = updatedPlayers.firstIndex(where: { $0.id == assignment.player }) {
                    updatedPlayers[idx].score += assignment.points
                }
                await actions {
                    GameAction.applyScore(player: assignment.player, delta: assignment.points)
                    GameAction.didScoreFeature(ScoreEvent(
                        featureID: outcome.featureID,
                        featureType: outcome.featureType,
                        totalPoints: assignment.points,
                        winners: [assignment.player]
                    ))
                }
            }
        }

        players = updatedPlayers
        let deckState = currentDeckState()
        let _updatedPlayers = updatedPlayers
        await actions {
            GameAction.setPlayers(_updatedPlayers)
            GameAction.setCurrentTile(nil)
            GameAction.setDeckState(deckState)
            GameAction.setActivePlayerIndex(finalActiveIndex)
            GameAction.setPhase(.finalScoring)
        }
    }

    private func buildMeeplePlacementOptions(
        tile: BoardTile,
        topology: TopologySnapshot,
        inventory: PlayerInventory
    ) -> MeeplePlacementOptions {
        guard let connectionMap = topology.tileFeatures[tile.instance.coordinate] else {
            return MeeplePlacementOptions(
                tileCoordinate: tile.instance.coordinate,
                meepleTargets: [],
                hutTargets: [],
                shamanTargets: [],
                inventory: inventory
            )
        }

        var meepleTargets: [FeatureID: MeepleTarget] = [:]
        var hutTargets: [FeatureID: MeepleTarget] = [:]
        var hutSystemsSeen: Set<AnyHashable> = []

        // If a river system feature exists on this tile, prefer exposing the hut option for that
        // system connection instead of the per-arm segments.
        let systemIDsOnTile: Set<AnyHashable> = Set(
            connectionMap.compactMap { connID, featureID in
                guard let feature = topology.features[featureID],
                      feature.type == .riverSystem,
                      let sys = feature.systemID
                else { return nil }
                return AnyHashable(sys)
            }
        )

        for connection in tile.definition.connections {
            guard let featureID = connectionMap[connection.id],
                  let feature = topology.features[featureID],
                  feature.memberTiles.contains(tile.instance.coordinate)
            else { continue }

            let hasMeeple = feature.occupants.contains(where: { occ in
                if case .tribeMember = occ.piece { return true }
                return false
            })
            let hasHut = feature.occupants.contains(where: { occ in
                if case .hut = occ.piece { return true }
                return false
            })

            switch feature.type {
            case .grassland:
                if meepleTargets[feature.id] == nil, !hasMeeple {
                    meepleTargets[feature.id] = MeepleTarget(
                        featureID: feature.id,
                        featureType: feature.type,
                        pose: .lying
                    )
                }
            case .forest, .riverSegment, .riverSystem:
                if meepleTargets[feature.id] == nil, !hasMeeple {
                    meepleTargets[feature.id] = MeepleTarget(
                        featureID: feature.id,
                        featureType: feature.type,
                        pose: .standing
                    )
                }
                if feature.type.isRiver,
                   hutTargets[feature.id] == nil,
                   !hasHut,
                   !systemHasHut(for: feature, in: topology) {
                    let systemKey: AnyHashable = feature.systemID.map(AnyHashable.init) ?? AnyHashable("feature-\(feature.id.rawValue)")

                    // If a riverSystem connection exists for this system, expose only that as the hut option.
                    if feature.type == .riverSegment, systemIDsOnTile.contains(systemKey) {
                        continue
                    }

                    guard !hutSystemsSeen.contains(systemKey) else { continue }
                    hutSystemsSeen.insert(systemKey)

                    hutTargets[feature.id] = MeepleTarget(
                        featureID: feature.id,
                        featureType: feature.type,
                        pose: nil
                    )
                }
            case .lake:
                // Lakes do not accept meeples or huts directly.
                continue
            }
        }

        let shaman = shamanTargets(for: topology)

        return MeeplePlacementOptions(
            tileCoordinate: tile.instance.coordinate,
            meepleTargets: Array(meepleTargets.values),
            hutTargets: Array(hutTargets.values),
            shamanTargets: shaman,
            inventory: inventory
        )
    }

    private func buildMeepleHighlights(
        tile: BoardTile,
        topology: TopologySnapshot,
        options: MeeplePlacementOptions
    ) -> MeepleHighlights {
        guard let connectionMap = topology.tileFeatures[tile.instance.coordinate] else {
            return .empty
        }

        let anchorLookup = Dictionary(uniqueKeysWithValues: tile.definition.visualAnchors?.features.map { ($0.connectionID, $0) } ?? [])
        let meepleSet = Set(options.meepleTargets.map { $0.id })
        let hutSet = Set(options.hutTargets.map { $0.id })
        var anchors: [MeepleHighlights.AnchorHighlight] = []

        for connection in tile.definition.connections {
            guard let featureID = connectionMap[connection.id],
                  let feature = topology.features[featureID],
                  feature.memberTiles.contains(tile.instance.coordinate),
                  feature.occupants.contains(where: { occ in
                      if case .hut = occ.piece { return false }
                      if case .tribeMember = occ.piece { return false }
                      return false
                  }) == false
            else { continue }

            guard let anchor = anchorLookup[connection.id] ?? fallbackAnchor(for: connection) else { continue }

            let hasMeeple = feature.occupants.contains { occ in
                if case .tribeMember = occ.piece { return true }
                return false
            }
            let hasHut = feature.occupants.contains { occ in
                if case .hut = occ.piece { return true }
                return false
            }

            if meepleSet.contains(feature.id),
               let pose = options.meepleTargets.first(where: { $0.id == feature.id })?.pose,
               !hasMeeple {
                anchors.append(.init(connectionID: connection.id,
                                     featureID: feature.id,
                                     featureType: feature.type,
                                     anchor: anchor,
                                     kind: .meeple(pose)))
            }

            if hutSet.contains(feature.id), !hasHut {
                anchors.append(.init(connectionID: connection.id,
                                     featureID: feature.id,
                                     featureType: feature.type,
                                     anchor: anchor,
                                     kind: .hut))
            }
        }

        guard !anchors.isEmpty else { return .empty }
        return MeepleHighlights(tileCoordinate: tile.instance.coordinate, anchors: anchors)
    }

    private func shamanTargets(for topology: TopologySnapshot) -> [ShamanTarget] {
        guard (currentTile?.special == .shaman || lastPlacedTile?.definition.special == .shaman),
              players.indices.contains(activePlayerIndex)
        else { return [] }

        let playerColor = players[activePlayerIndex].id
        var targets: [ShamanTarget] = []

        for feature in topology.features.values {
            for (index, occupant) in feature.occupants.enumerated() {
                guard occupant.player == playerColor else { continue }
                if case .tribeMember = occupant.piece {
                    targets.append(ShamanTarget(
                        featureID: feature.id,
                        occupantIndex: index,
                        player: occupant.player,
                        piece: occupant.piece
                    ))
                }
            }
        }

        return targets
    }

    private func systemHasHut(for feature: Feature, in topology: TopologySnapshot) -> Bool {
        guard feature.type.isRiver else { return false }
        let system = feature.systemID
        return topology.features.values.contains { other in
            guard other.type.isRiver else { return false }
            // If we have a system ID, match on it; otherwise, only match the same feature.
            if let system {
                guard other.systemID == system else { return false }
            } else {
                guard other.id == feature.id else { return false }
            }
            return other.occupants.contains {
                if case .hut = $0.piece { return true }
                return false
            }
        }
    }

    private func placementMessage(for errors: [PlacementValidationError]) -> String {
        guard !errors.isEmpty else { return "Invalid placement." }
        if errors.count == 1, let first = errors.first {
            return describe(first)
        }
        let descriptions = errors
            .map(describe)
        return descriptions.joined(separator: "\n")
    }

    private func fallbackAnchor(for connection: TileConnection) -> VisualAnchor? {
        let direction = connection.from.direction ?? connection.to.direction
        let point: (Double, Double)
        switch direction {
        case .north:
            point = (0.5, 0.1)
        case .south:
            point = (0.5, 0.9)
        case .east:
            point = (0.9, 0.5)
        case .west:
            point = (0.1, 0.5)
        case .center, .none:
            point = (0.5, 0.5)
        }
        return VisualAnchor(connectionID: connection.id, type: connection.featureType.rawValue, x: point.0, y: point.1)
    }

    private func deduplicateDefinitions(_ definitions: [TileDefinition]) -> (lookup: [TileDefinition.ID: TileDefinition], duplicates: [TileDefinition.ID]) {
        var lookup: [TileDefinition.ID: TileDefinition] = [:]
        var duplicates = Set<TileDefinition.ID>()

        for definition in definitions {
            if lookup[definition.id] != nil {
                duplicates.insert(definition.id)
                continue
            }
            lookup[definition.id] = definition
        }

        return (lookup, Array(duplicates).sorted())
    }

    private func describe(_ error: PlacementValidationError) -> String {
        switch error {
        case .tileAlreadyPlaced:
            return "A tile already occupies that coordinate."
        case .noAdjacentTile:
            return "Placement must touch at least one existing tile."
        case let .edgeMismatch(direction):
            return "\(direction.displayName) edge doesn't match its neighbor."
        }
    }

#if DEBUG
    func debugSetCurrentTile(_ tile: TileDefinition?, bonusTurn: Bool) {
        currentTile = tile
        isBonusTurn = bonusTurn
    }
#endif
}

private extension Direction {
    var displayName: String {
        switch self {
        case .north: return "North"
        case .east: return "East"
        case .south: return "South"
        case .west: return "West"
        case .center: return "Center"
        }
    }
}
