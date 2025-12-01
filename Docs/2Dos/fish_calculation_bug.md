The issue lies in how `TopologyManager` calculates the total fish count for a Lake when integrating a new tile.

### The Root Cause
In `TopologyManager.integrate`, the code calculates the total fish for the lake by summing the fish assets of the tile's connections. However, it explicitly filters the connections to **only include River types**, ignoring `LAKE` connections.

If the new tile database (`tile_db_new`) defines the fish assets on the **Lake Center** connection (type `LAKE`) instead of distributed on the **River Arms** (type `RIVER_SEGMENT`), the current filter excludes them. Consequently, the Lake Feature is created with `fish: 0`.

When scoring happens:
1.  The `FeatureScorer` correctly identifies the connected lakes via `terminatingLakes`.
2.  It looks up those lakes in the topology.
3.  It adds their fish count to the score.
4.  Since the lakes were initialized with 0 fish (due to the filter), the score remains 5 (4 tiles + 1 river fish) instead of 7.

### The Fix
We must update `TopologyManager.swift` to include `.lake` features when summing fish assets during integration.

#### Modified `Modules/HunterGatherersCore/Sources/HunterGatherersCore/Topology/TopologyManager.swift`

```swift
<<<<
        if tile.definition.hasLake {
            let fish = tile.definition.connections
                .filter { $0.featureType.isRiver }
                .reduce(0) { $0 + $1.assets.fish }
            lakeFeatureID = createLakeFeature(for: tile, fish: fish)
        } else {
====
        if tile.definition.hasLake {
            // Fix: Include both River arms AND Lake connections when summing fish.
            // Some databases place fish on the arms, others on the central lake node.
            let fish = tile.definition.connections
                .filter { $0.featureType.isRiver || $0.featureType == .lake }
                .reduce(0) { $0 + $1.assets.fish }
            lakeFeatureID = createLakeFeature(for: tile, fish: fish)
        } else {
>>>>
```

### Git Commit
```bash
git commit -m "Fix missing lake fish scoring in TopologyManager" -m "The integration logic previously filtered for '.isRiver' when calculating lake fish totals. This caused 0 points to be assigned to lakes if the fish assets were defined on a 'LAKE' connection type in the database (common in the new DB schema). The filter now explicitly includes .lake types."
```
