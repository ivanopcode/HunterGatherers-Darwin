# System Design Document: Mechanics & Logic

**Project:** Carcassonne: Hunters & Gatherers (2020 Edition)
**Version:** 3.0
**Scope:** Core Rules, Data Modeling, State Machine, Static Assets

---

## 1. Global Constants & Inventory

### 1.1 Tile Inventory
*   **Total Unique Tiles:** 95
*   **Start Tile:** 1 specific definition (Fixed ID `START_01`).
*   **Regular Deck:** 78 tiles (Standard back).
*   **Menhir Deck:** 16 tiles (Special back).
*   **Deck Behavior:** Decks are **hardcoded collections** of static data objects. They are not procedurally generated. Loaders may warn if counts deviate, but shipping data must match the split above. Current `tile_db.json` satisfies this split (95 total).

### 1.2 Player Assets (Per Player)
*   **Count:** 2 to 5 Players.
*   **Colors:** Yellow, Red, Green, Blue, Violet.
*   **Meeples (Tribe Members):**
    *   **Supply:** 5 (Available for placement on the map).
    *   **Roles:** Hunter (Grassland), Gatherer (Forest), Fisherman (River Segment).
    *   **Score Marker:** 1 (Virtual representation on the UI score track).
*   **Huts:** 3 (Available for placement on the map).
    *   **Role:** Fishing Hut (River System).
*   **UI Note:** There are no physical "50/100" scoring tokens. The system tracks score as a raw unbounded `Integer`.

### 1.3 Game Modes & Scalability
*   **Initial Scope (MVP):** **Hot-Seat Mode**.
    *   All players interact via a single shared device.
    *   Input Source: Touch events on the local UI routed to the Active Player context.
*   **Architecture Constraint:** The Core Engine must be decoupled from the Input Source to support future **Bot Agents** and **Network Play**. The State Machine must not poll hardware inputs directly; it must wait for abstract `GameAction` events.

---

## 2. Conceptual Data Model

### 2.1 Enumerated Types (Enums)
*   **TerrainType:** `GRASS`, `FOREST`, `RIVER`.
*   **FeatureType:** `FOREST`, `RIVER_SEGMENT`, `RIVER_SYSTEM`, `GRASSLAND`.
*   **AnimalType:** `MAMMOTH`, `AUROCHS`, `DEER`, `TIGER`.
*   **SpecialAction:** `NONE`, `LOGBOAT`, `HUNTING_TRAP`, `SHAMAN`.
*   **PassiveModifier:** `NONE`, `WILDFIRE`, `PIT_TRAP`, `RAFT`, `MUSHROOMS`.
*   **PlayerType:** `LOCAL_HUMAN`, `AI_AGENT` (Future), `REMOTE_NETWORK` (Future).

### 2.2 The Tile Prototype (Static Data)
A "Tile Prototype" defines the immutable properties of a card face. It assumes a default 0° North orientation.

#### 2.2.1 Edge Topology (12-slot system)
To model rivers that split grasslands, each edge is split into three slots (Left, Center, Right), yielding 12 slots around the tile:
* **North:** slots 0,1,2 (left, center, right)
* **East:** slots 3,4,5
* **South:** slots 6,7,8
* **West:** slots 9,10,11

**Keyword → slots (used in `connections.connects`):**
* `N` → [0,1,2]; `N_LEFT` → [0]; `N_RIVER` → [1]; `N_RIGHT` → [2]
* `E` → [3,4,5]; `E_LEFT` → [3]; `E_RIVER` → [4]; `E_RIGHT` → [5]
* `S` → [6,7,8]; `S_LEFT` → [6]; `S_RIVER` → [7]; `S_RIGHT` → [8]
* `W` → [9,10,11]; `W_LEFT` → [9]; `W_RIVER` → [10]; `W_RIGHT` → [11]

Neighbor merge rules: opposing slots connect (e.g., N_LEFT ↔ S_RIGHT, N_RIVER ↔ S_RIVER, N_RIGHT ↔ S_LEFT; E_LEFT ↔ W_RIGHT, etc.). Forest/grass edges still occupy their full edge (all three slots).
*   **Structure: TileDefinition**
    *   **ID:** `String` (Unique Key, e.g., "REG_01", "MEN_04").
    *   **CanonicalEdges:** `Map<Direction, TerrainType>` (N, E, S, W).
    *   **InternalConnections:** `List<Connection>` (Defines which edge slots connect).
    *   **HasLake:** `Boolean` (True if the river segments terminate in a central lake).
    *   **Assets:** FishCount (`Int`), Animals (`List`), Mushrooms (`Int`), HasMenhir (`Bool`).
    *   **SpecialLogic:** `SpecialAction` OR `PassiveModifier`.
    *   **VisualAnchors:** `List<AnchorPoint>`
        *   *Purpose:* Defines 2D coordinates (0.0 to 1.0) for UI hit-testing and rendering.
        *   *Data:* `FeatureIndex` (links to connection), `Type`, `X`, `Y`.


### 2.3 The Tile Instance (Dynamic Data)
An "Instance" is a reference to a Prototype placed on the board.
*   **Structure: TileInstance**
    *   **DefinitionID:** `String` (Reference to TileDefinition).
    *   **Coordinate:** `Vector2` (Grid X, Y).
    *   **Rotation:** `Integer` (0, 90, 180, or 270 degrees).
    *   **Method: GetRotatedEdges()**: Returns the TerrainTypes at N/E/S/W after applying `Rotation`.

### 2.4 The Feature Entity (Graph Node)
A "Feature" is a runtime entity formed by connected map segments.
*   **Structure: Feature**
    *   **ID:** `Integer` (Unique Runtime ID).
    *   **Type:** `FeatureType`.
    *   **MemberTiles:** `List<TileInstance>`.
    *   **OpenConnectors:** `Integer` (If 0, Feature is Closed).
    *   **Occupants:** `List<Piece>` (Format: `{PlayerColor, PieceType}`).
    *   **FishCount:** `Integer` (Specific to this segment).

#### 2.4.1 Conceptual Topology: Dual-Layer River Graph
To support the distinct mechanics of Fishermen and Huts, the game world maintains two layers of connectivity for rivers:

1.  **River Segment (The "Flow"):**
    *   **Definition:** A continuous line of river water.
    *   **Terminators:** Blocks connectivity at a **Spring** (Source), a **Lake**, or a **Loop**.
    *   **Role:** Used for **Fisherman (Meeple)** placement and **Mid-Game Scoring**.
    *   **Graph Logic:** If Tile A (River) connects to Tile B (Lake), they do **not** merge into the same `RIVER_SEGMENT`.

2.  **River System (The "Network"):**
    *   **Definition:** A collection of River Segments connected together via **Lakes**.
    *   **Connectivity:** Fish swim through lakes; lakes bridge connections between segments.
    *   **Role:** Used for **Fishing Hut** placement and **End-Game Scoring**.
    *   **Graph Logic:** If Tile A (River) connects to Tile B (Lake), they **do** merge into the same `RIVER_SYSTEM`.

### 2.5 The Player Entity
*   **Structure: Player**
    *   **Color:** `PlayerColor`.
    *   **Controller:** `PlayerType` (Determines input source).
    *   **Score:** `Integer`.
    *   **Inventory:** `MeepleCount` (0-5), `HutCount` (0-3).

---

## 3. The Game Loop (State Machine)

The State Machine emits events to request input. It does not handle UI logic.

### Phase 0: Initialization
1.  **Load Data:** Ingest 95 JSON Tile Definitions.
2.  **Build Decks:** `RegularDeck` (78 IDs, Shuffled), `MenhirDeck` (16 IDs, Shuffled).
3.  **Board Setup:** Place `Start Tile` at `(0,0)`, Rotation `0`.
4.  **Player Setup:** Assign colors, set Scores to 0, Fill Supplies.
5.  **Active Player:** The implementation uses a deterministic start player (seat index 0) so all multiplayer peers agree without a shared random seed. (The physical game randomizes the start player; a future manifest-seeded shuffle could restore that while staying deterministic across peers.)

### Phase 1: Tile Draft & Placement
1.  **Draw Step:**
    *   Pop 1 ID from `MenhirDeck` (if Bonus) or `RegularDeck`.
    *   **Validation:** If no legal moves exist for this tile, discard, reshuffle into deck, draw again.
2.  **Input Request:**
    *   Engine emits: `Event: AwaitingPlacement(TileID, ActivePlayer)`.
    *   **Hot-Seat Logic:** UI enables Drag-and-Drop for `LocalHuman`.
3.  **Input Resolution:**
    *   Engine receives: `Action: CommitPlacement(Coordinate, Rotation)`.
    *   *Constraint:* Verify `Coordinate/Rotation` is valid against neighbors.
4.  **Commit Step:** Place `TileInstance` in Grid.

### Phase 2: Topology Update (Merge Logic)
1.  **Graph Union:**
    *   For each edge touching a neighbor: If Types match, perform `Union(Feature A, Feature B)`.
    *   **River System Merge:** If new tile connects River Segments via a Lake, merge into one `RIVER_SYSTEM`.
    *   **River Segment Merge:** Merge River Segments *only* if the connection is direct water-to-water. Lakes break this merge.
2.  **Update Occupancy:** Merged feature aggregates occupants from parents.

### Phase 3: Immediate Action Resolution
Check `TileDefinition.SpecialAction`. If present, execute **now**:
*   **LOGBOAT:** Score `(Count of Lakes in System * 2)`.
*   **HUNTING_TRAP:** Score Animals in `Intersection(3x3 Grid, Connected Grassland)`. Mark animals `Scavenged`.
    *   *Spatial Constraint:* Only animals on the trap tile and its 8 orthogonal/diagonal neighbors are eligible.
    *   *Topology Constraint:* A neighboring tile only contributes if its grassland segment is connected to the trap’s grassland.
*   **SHAMAN:**
    *   Engine emits: `Event: AwaitingShamanTarget(ActivePlayer)`.
    *   Engine receives: `Action: ReturnMeeple(MeepleID)`.
    *   *Constraint:* Cannot return Huts.

### Phase 4: Player Decision (Atomic Action)
1.  **Input Request:**
    *   Engine emits: `Event: AwaitingMeepleAction(ActivePlayer)`.
    *   **Hot-Seat Logic:** UI highlights valid slots on the *current tile*.
2.  **Input Resolution:**
    *   Engine receives **exactly one**:
        *   `Action: PlaceMeeple(Standard, FeatureID)` (Forest/River Segment)
        *   `Action: PlaceMeeple(Lying, FeatureID)` (Grassland)
        *   `Action: PlaceHut(SystemID)` (River System)
        *   `Action: Pass`
3.  **Validation:**
    *   **Meeples:** Target Feature `OccupantCount` must be 0.
    *   **Fishermen:** Can be placed on a segment even if the *System* has a Hut.
    *   **Huts:** Target `RiverSystem` must have `HutCount == 0`. Can be placed even if segments have Fishermen.

### Phase 5: Feature Scoring & Cleanup
1.  **Detection:** Identify Forests/River Segments that became **Closed** in Phase 2.
2.  **Majority Resolution:** Max Meeple count wins. Ties share full points.
3.  **Point Award:**
    *   **Forest:** `(Tiles * 2) + (MushroomGroups * 3)`.
    *   **River Segment:** `(Tiles * 1) + (Fish * 1)`.
4.  **Cleanup:** Return Fishers/Gatherers. **Keep** Hunters/Huts.

### Phase 6: Bonus Turn Evaluation
1.  **Check:** Did Phase 5 **close** a Forest with `HasMenhir == True`? Closure alone triggers the bonus — occupancy/scoring is not required (matches the physical 2020 rules).
2.  **Guard:** `MenhirDeck > 0` AND `!IsBonusTurn`.
3.  **Branch:**
    *   **Yes:** Set `IsBonusTurn = True` (the **Active Player** keeps the turn, even if another player owned/scored the forest). Jump to **Phase 1**.
    *   **No:** Proceed to Phase 7.
4.  **Empty Menhir / No Legal Menhir Placement:** If no Menhir draw is possible (empty deck) or no Menhir tile has a legal placement, skip the bonus; clear bonus state and continue to next player.

### Phase 7: End Turn
1.  Set `IsBonusTurn = False`.
2.  **Game End Check:** If `RegularDeck` Empty $\rightarrow$ **Final Scoring**.
3.  Else: Increment Player Index $\rightarrow$ **Phase 1**.

---

## 4. Scoring Mechanics & Algorithms

### 4.1 Mid-Game Scoring (Triggered by Closure)

#### **A. River Segments (Fishermen)**
*   **Scope:** A single River Segment (Layer A Topology).
*   **Trigger:** When both ends terminate (Spring, Lake, or Loop).
*   **Calculation:** `(1 Point per Tile) + (1 Point per Fish in Segment)`.
*   **Cleanup:** Return Meeple to supply immediately.
*   **Note:** Huts on the same system do *not* affect this scoring.

#### **B. Forests (Gatherers)**
*   **Scope:** Iterate closed `FOREST` entities.
*   **Calculation:** `(Total Tiles * 2) + (Total Mushrooms * 3)`.
*   **Menhir:** If present in a **closed** forest, triggers a Bonus Turn (see Phase 6), whether or not the forest was occupied/scored. If absent, surface feedback: `"Forest completed. No Menhir present."`

### 4.2 End-Game Scoring (Triggered by Game End)

#### **A. River Systems (Huts)**
*   **Scope:** The entire connected River System (Layer B Topology), bridging across Lakes.
*   **Calculation:** `(Total Fish in System * 1)`.
*   **Exclusions:** Do **not** score points for tiles. Do **not** score lakes (unless modified by Menhir).
*   **Majority:** Player with most Huts wins.
*   **Persistence:** Huts are never returned during the game.

#### **B. Grasslands (Hunters)**
*   **Scope:** Iterate all distinct `GRASSLAND` entities.
*   **Modifiers:**
    *   **WILDFIRE:** `TotalTigers = 0`.
    *   **PIT_TRAP:** Splits Grassland into `ZoneA` (Trap+Neighbors, 2x points) and `ZoneB` (Rest, 1x points).
*   **Calculation:**
    1.  **Tiger Logic:** Tigers eat `ZoneB` Deer first (lowest value), then `ZoneA` Deer.
    2.  **Score:** `(Mammoth * 3) + (Aurochs * 2) + (RemainingDeer * Value)`.
    3.  **Exclude:** Animals marked `Scavenged`.

---

## 5. Edge Cases & Competition

*   **Feature Merging:** If a tile connects two occupied features (e.g., Forest A [Red] + Forest B [Blue]), they merge into Forest C [Red, Blue].
    *   **Restriction:** Active player cannot place a *new* meeple on Forest C during that turn.
    *   **Scoring:** If Forest C closes, Red and Blue tie (1 vs 1) and both score full points.
*   **Instant Scoring:** If a player places a tile that closes a feature, and that feature is unoccupied, they may place a Meeple on it, score it immediately, and return the Meeple in the same turn.

---

## 6. Static Data Schema (JSON)

Note: The full database defining all 95 tiles (Start, Regular, and Menhir decks) is provided as a separate attachment: tile_db.json. The schema below illustrates the structure used in that file. Use `GRASSLAND` (not `GRASS`) for feature types; edges remain `GRASS` in the `edges` dictionary.

```json
{
  "tiles": [
    {
      "id": "REG_001",
      "deck": "REGULAR",
      "edges": { "N": "FOREST", "E": "RIVER", "S": "GRASS", "W": "RIVER" },
      "connections": [
        { "id": 0, "type": "RIVER_SEGMENT", "connects": ["E_RIVER", "W_RIVER"] },
        { "id": 1, "type": "GRASSLAND", "connects": ["S"] } 
      ],
      "assets": {
        "fish": 1,
        "animals": [],
        "mushrooms": 0,
        "menhir": false
      },
      "special": "NONE",
      "visual_anchors": {
        "features": [
          { 
            "feature_connection_id": 0, 
            "type": "RIVER",
            "anchor_x": 0.5,    
            "anchor_y": 0.5     
          },
          {
            "feature_connection_id": 1,
            "type": "GRASS",
            "anchor_x": 0.2,
            "anchor_y": 0.8     
          }
        ]
      }
    },
    {
      "id": "MEN_04",
      "deck": "MENHIR",
      "edges": { "N": "GRASS", "E": "GRASS", "S": "GRASS", "W": "GRASS" },
      "connections": [
        { "id": 0, "type": "GRASSLAND", "connects": ["N", "E"] }
      ],
      "assets": {
        "fish": 0,
        "animals": ["MAMMOTH", "TIGER"],
        "mushrooms": 0,
        "menhir": false
      },
      "special": "HUNTING_TRAP",
      "visual_anchors": {
        "features": [
           { "feature_connection_id": 0, "type": "GRASS", "anchor_x": 0.5, "anchor_y": 0.5 }
        ]
      }
    }
  ]
}
```

**Official start tile (`START_01`)**  
Edges: N: RIVER, E: GRASS, S: FOREST, W: FOREST  
```json
{
  "id": "START_01",
  "deck": "START",
  "edges": { "N": "RIVER", "E": "GRASS", "S": "FOREST", "W": "FOREST" },
  "connections": [
    { "id": 0, "type": "RIVER_SEGMENT", "connects": ["N_RIVER"] },
    { "id": 1, "type": "FOREST", "connects": ["S", "W"] },
    { "id": 2, "type": "GRASSLAND", "connects": ["E", "N_LEFT", "N_RIGHT"] }
  ],
  "assets": {
    "fish": 1,
    "animals": [ "AUROCHS" ],
    "mushrooms": 0,
    "menhir": false
  },
  "special": "NONE"
}
```
