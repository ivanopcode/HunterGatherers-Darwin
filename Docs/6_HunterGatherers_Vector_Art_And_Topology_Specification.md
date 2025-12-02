# HunterGatherers: Vector Art & Topology Specification
**Version:** 2.6
**Scope:** Rendering Logic, SVG Architecture, and Topology Standards

---

## 1. Technical Foundation

### 1.1 Canvas & Coordinate Space
*   **Dimensions:** `400 x 400` (unitless).
*   **Origin:** `(0,0)` at Top-Left.
*   **Output Format:** SVG 1.1 (preferred) or 2.0.
*   **Scaling:** Assets are vector-based and must scale infinitely. Do not use `px` units in the root tag; strictly use `viewBox="0 0 400 400"`.

### 1.2 The 12-Slot Logical Grid
To ensure perfect alignment between tiles, edge connections are determined by dividing every card edge into 3 logical slots.

*   **Slot Interval:** 133.33 units.
*   **Center Points:** 67 (16.6%), 200 (50%), 333 (83.3%).

| Edge | Left Slot (L) | Center Slot (C) | Right Slot (R) |
| :--- | :--- | :--- | :--- |
| **North (y=0)** | `67, 0` | `200, 0` | `333, 0` |
| **East (x=400)** | `400, 67` | `400, 200` | `400, 333` |
| **South (y=400)** | `333, 400` | `200, 400` | `67, 400` |
| **West (x=0)** | `0, 333` | `0, 200` | `0, 67` |

**Critical Rule:** Any feature connecting to an edge must visually center on or encompass these coordinates.

### 1.3 Concept: The 12-Slot Connectivity Topology
To describe tile logic strictly, every edge uses three slots—Left (L), Center (C), Right (R)—yielding 12 addressable connection points.

**JSON Notation:**
When defining connectivity in `tile_db.json`, we explicitly list **every slot** that belongs to a feature.

### 1.4 Topological Rules
*   **Full Edge Rule:** If a feature type (Forest) occupies an edge, it **MUST** occupy the **ENTIRE** edge (all three slots: L, C, R). Forest NEVER partially occupies an edge.
*   **River Bank Rule:** If the Center Slot (C) of an edge is `RIVER` (or `RIVER_SEGMENT`), the adjacent Left (L) and Right (R) slots **MUST be GRASSLAND**. Rivers topologically flow through grasslands; they do not cut directly through forests.
*   **Grassland Pocket Rule:** Grassland pockets can occupy any number of slots (1, 2, or 3) depending on how rivers and forests divide the terrain.

---

## 2. Data Normalization: YAML to JSON

The Source of Truth for tiles is the `.yaml` file using strict 12-slot notation. The Game Engine, however, uses a simplified 4-edge model for placement validation.

### 2.1 The Center-Slot Reduction Rule
When generating `tile_db.json`, the high-level `edges` dictionary is derived from the **Center Slot** of the YAML definition.

| YAML Definition `[L, C, R]` | Derived JSON Value |
| :--- | :--- |
| `[G, G, G]` | `"GRASS"` |
| `[F, F, F]` | `"FOREST"` |
| `[G, R, G]` | `"RIVER"` |

### 2.2 Connection Array Granularity
While the edge definitions are simplified, the `connections` array in the JSON **must** retain specific slot IDs to allow the Topology Manager to build the correct graph.
*   *YAML:* `connects: [N_CENTER, E_CENTER]`
*   *JSON:* `"connects": ["N_CENTER", "E_CENTER"]` (Transferred verbatim).

---

## 3. Palette & Style Guide

### 3.1 Color References
Use these exact hex codes to maintain consistency across the deck.

| Element | Fill Color | Stroke / Detail | Logic Map |
| :--- | :--- | :--- | :--- |
| **Grassland** | `#e4d96f` | `#d4c95f` (Texture) | `GRASSLAND` |
| **Forest** | `#2e7d32` | `#2c6e38` (Width: 4) | `FOREST` |
| **Forest Detail** | `#1b5e20` | (Opacity: 0.3-0.4) | *Texture* |
| **River** | `#4fa4d6` | `#1e88e5` (Width: 2) | `RIVER_SEGMENT` |
| **Lake** | `#4fa4d6` | `#1e88e5` (Width: 3) | `LAKE` |
| **Menhir** | `#90a4ae` | `#546e7a` | *Bonus Mechanic* |
| **Fish** | `#ff7043` | `#bf360c` | *Scoring* |
| **Assets (Animals)** | *Various* | `#5d4037` | *Scoring* |
| **Border** | `none` | `#333333` (Width: 4) | N/A |

### 3.2 Layer Z-Index (Rendering Order)
Correct layering is critical for preventing visual bugs where forests cut off lake strokes or rivers show seams.

1.  **Defs:** Patterns, filters.
2.  **Base Background:** Full rect (usually Grassland).
3.  **River Arms (Water Only):** `path` elements for rivers entering the tile. **Crucial:** Drawn *before* forests and lakes.
4.  **Forest Caps/Features:** `path` elements for forests.
5.  **Lake Body (Water Only):** `circle` elements. **Crucial:** Drawn *on top* of River Arms and Forest Caps to mask seams and ensure a perfect circle shape.
6.  **Banks/Strokes:** `path` elements for river/lake outlines (stroke only, no fill).
7.  **Assets:** Fish, Animals, Menhirs.
8.  **Debug Layer:** Slot markers, ID text.
9.  **Border:** Inner stroke.

---

## 4. Terrain Implementation Guide

### 4.1 The "Dominant Layer" Strategy
1.  Identify the **Dominant Feature** (largest area or feature requiring complex carving).
2.  Draw as a `<rect>` filling 400x400.
3.  Draw other features as "patches" carved on top.

**When to use Forest as Base:**
- Forest occupies 2+ edges (e.g., W+S connected, or W+N+E)
- Forest needs to curve inward to touch a river

**When to use Grassland as Base:**
- Grassland is the dominant terrain
- Forest only occupies 1 edge (simple cap)

### 4.2 The "Full Edge" Rule
**CRITICAL:** If a forest occupies an edge, it must visually cover the **ENTIRE edge** from corner to corner.
*   Forest edges are ALWAYS `[F, F, F]` — never partial.
*   The forest may curve inward from the edge, but it must START at the full edge.

### 4.3 The "Pinch" Rule
If two different features share a corner (e.g., North Grass and East Forest), they must stop short (**2 units**) of the corner to leave a visual gap.
*   **NE Corner Pinch:** Forest starts at `(400, 2)` instead of `(400, 0)`
*   **SE Corner Pinch:** Forest starts at `(398, 400)` instead of `(400, 400)`
*   **SW Corner Pinch:** Forest starts at `(2, 400)` instead of `(0, 400)`
*   **NW Corner Pinch:** Forest starts at `(0, 2)` instead of `(0, 0)`

### 4.4 Construction Recipe: The "Bay"
To create natural-looking bays carved into a dominant feature:
1.  **Move** to Edge Start with pinch (e.g., `M 0 2` for West edge starting at NW pinch).
2.  **Line** to Edge End with pinch (e.g., `L 0 398` for West edge ending at SW pinch).
3.  **Curve** deeply inward (`Q`) to carve the shape.
4.  **Close** path with `Z`.

**Example - East Grass Bay on Forest Base:**
```xml
<path d="M400 2 L400 398 Q 250 200 400 2 Z" fill="url(#grassPattern)" />
```

### 4.5 Pinched Forest Caps

When two separate forest caps occupy adjacent edges (e.g., West and South), they must remain visually separated. Each cap is drawn as an independent shape that covers its full edge but is "pinched" at the corners.

**Forest Cap Path Templates:**

**West Edge Cap:**
```xml
<path d="M0 2 L0 398 Q 120 200 0 2 Z" fill="url(#forestPattern)" stroke="#2c6e38" stroke-width="4"/>
```

**East Edge Cap:**
```xml
<path d="M400 2 L400 398 Q 280 200 400 2 Z" fill="url(#forestPattern)" stroke="#2c6e38" stroke-width="4"/>
```

**North Edge Cap:**
```xml
<path d="M2 0 L398 0 Q 200 120 2 0 Z" fill="url(#forestPattern)" stroke="#2c6e38" stroke-width="4"/>
```

**South Edge Cap:**
```xml
<path d="M2 400 L398 400 Q 200 250 2 400 Z" fill="url(#forestPattern)" stroke="#2c6e38" stroke-width="4"/>
```

**Control Point Depth:**
| Depth | Control Point Offset | Use Case |
|-------|---------------------|----------|
| Shallow | 80-100 units | Minimal intrusion, more grassland |
| Standard | 120 units | Default forest cap |
| Deep | 140-160 units | Forest touching lake/river |

**Corner Pinch Coordinates:**
| Corner | Coordinates | Adjacent Edges |
|--------|-------------|----------------|
| NW | (2, 2) | N starts at x=2, W starts at y=2 |
| NE | (398, 2) | N ends at x=398, E starts at y=2 |
| SW | (2, 398) | S starts at x=2, W ends at y=398 |
| SE | (398, 398) | S ends at x=398, E ends at y=398 |

**When to Use Pinched Caps:**
| Scenario | Technique |
|----------|-----------|
| Single forest edge | Standard cap (can use 0/400 at corners) |
| Two adjacent forest edges, **connected** | Single merged path covering both edges |
| Two adjacent forest edges, **not connected** | Pinched caps (this technique) |
| Opposite forest edges (N+S or W+E) | Either technique works (no shared corner) |

**Example: Two Adjacent Non-Connected Caps (W + S):**
```xml
<!-- West Forest Cap -->
<path d="M0 2 L0 398 Q 120 200 0 2 Z"
      fill="url(#forestPattern)" stroke="#2c6e38" stroke-width="4"/>

<!-- South Forest Cap -->
<path d="M2 400 L398 400 Q 200 250 2 400 Z"
      fill="url(#forestPattern)" stroke="#2c6e38" stroke-width="4"/>
```

**Forest Detail Circles:**
```xml
<!-- West cap details -->
<g fill="#1b5e20" opacity="0.4">
  <circle cx="30" cy="100" r="20"/>
  <circle cx="50" cy="200" r="25"/>
  <circle cx="30" cy="300" r="20"/>
</g>

<!-- South cap details -->
<g fill="#1b5e20" opacity="0.4">
  <circle cx="100" cy="380" r="20"/>
  <circle cx="200" cy="350" r="30"/>
  <circle cx="300" cy="380" r="20"/>
</g>
```

### 4.6 Non-Connected Forests on Adjacent Edges

When a **multi-edge connected forest** (e.g., N+E) is adjacent to a **single-edge cap** (e.g., W), the pinched caps technique alone doesn't create enough visual separation. The multi-edge forest must curve **inward** at the shared corner.

**Key Insight:**
- The **cap** uses standard pinched technique (curves to ~100-120 inward)
- The **connected forest** curves inward at the shared corner (to ~140), then continues to its other edge
- The gap between x≈100 (cap peak) and x≈140 (connected forest curve) creates visible separation

**Visual Gap Calculation:**
| Element | Inward Peak X | Notes |
|---------|---------------|-------|
| W Cap | ~100 | Standard pinched cap |
| N+E Forest curve | ~140 | Curves inward at NW corner |
| **Gap width** | ~40 units | Visible grassland channel |

**Example: N+E Connected Forest + W Cap**

```
     N edge (forest)
  ┌─────────────────────┐
  │ NE connected forest │
  │    curves inward    │
  │      at NW ↙        │
W │                     │ E edge
cap│    ←gap→           │ (forest)
  │                     │
  │      GRASSLAND      │
  └─────────────────────┘
        S edge (grass)
```

**W Cap (standard pinched):**
```xml
<path d="M0 2 L0 398 Q 100 200 0 2 Z" fill="url(#forestPattern)"/>
```
- Covers full W edge (y=2 to y=398)
- Curves inward with control point at x=100

**N+E Connected Forest (curved inward at NW):**
```xml
<path d="M0 0 L400 0 L400 398
         Q 280 280 200 280
         Q 140 280 140 140
         Q 140 60 0 0 Z"
      fill="url(#forestPattern)"/>
```

Breakdown:
- `M0 0` — Start at NW corner (covers N_LEFT)
- `L400 0` — Along N edge to NE corner
- `L400 398` — Down E edge (pinched at SE)
- `Q 280 280 200 280` — Curve inward toward S grass
- `Q 140 280 140 140` — Continue curving, pass through (140, 140)
- `Q 140 60 0 0` — Curve back to NW corner

The path passes through (140, 140), creating an indentation that separates from the W cap's peak at x=100.

**Stroke Borders:**

Both forests get their own stroke border, which visually reinforces the separation:
```xml
<path d="..." fill="url(#forestPattern)" stroke="#2c6e38" stroke-width="4"/>
```

**When to Use This Technique:**
| Scenario | Technique |
|----------|-----------|
| Two single-edge caps (e.g., W + S) | Pinched caps (v2.4) |
| Multi-edge forest + single cap on adjacent edge | **Curved inward (this technique)** |
| Connected forests (same feature) | Single merged path, no gap needed |

**Adaptation for Other Corner Combinations:**

**N+W Connected + E Cap (gap at NE corner):**
```xml
<!-- E Cap -->
<path d="M400 2 L400 398 Q 300 200 400 2 Z"/>

<!-- N+W Connected (curves inward at NE) -->
<path d="M0 0 L400 0
         Q 340 60 260 140
         Q 260 280 200 280
         Q 120 280 0 398
         L0 0 Z"/>
```

**S+E Connected + N Cap (gap at NE corner):**
```xml
<!-- N Cap -->
<path d="M2 0 L398 0 Q 200 100 2 0 Z"/>

<!-- S+E Connected (curves inward at NE) -->
<path d="M400 2
         Q 340 60 260 140
         Q 260 200 280 280
         Q 320 320 400 398
         L0 400 L0 400
         Q 200 280 400 2 Z"/>
```

**Complete Example:**
```xml
<!-- Base grassland -->
<rect width="400" height="400" fill="url(#grassPattern)"/>

<!-- N+E Connected Forest (curves inward at NW) -->
<path d="M0 0 L400 0 L400 398
         Q 280 280 200 280
         Q 140 280 140 140
         Q 140 60 0 0 Z"
      fill="url(#forestPattern)" stroke="#2c6e38" stroke-width="4"/>

<!-- W Cap (pinched, separate) -->
<path d="M0 2 L0 398 Q 100 200 0 2 Z"
      fill="url(#forestPattern)" stroke="#2c6e38" stroke-width="4"/>
```

**Result:** Both forests cover their full edges. A ~40 unit wide grassland channel runs diagonally between them at the NW area, clearly showing they are separate features.

**Forest Detail Placement:**

Keep detail circles away from the gap area to avoid visual confusion:
```xml
<!-- N+E forest details - placed away from NW -->
<g fill="#1b5e20" opacity="0.4">
  <circle cx="200" cy="50" r="25"/>   <!-- N edge center -->
  <circle cx="320" cy="60" r="30"/>   <!-- NE area -->
  <circle cx="360" cy="150" r="25"/>  <!-- E edge -->
  <circle cx="250" cy="180" r="20"/>  <!-- Interior -->
</g>

<!-- W cap details - stay within cap bounds -->
<g fill="#1b5e20" opacity="0.4">
  <circle cx="25" cy="100" r="16"/>
  <circle cx="40" cy="200" r="20"/>
  <circle cx="25" cy="300" r="16"/>
</g>
```

---

## 5. River Implementation Guide

### 5.1 River Specifications
*   **River Width:** 40 units (stroke-width).
*   **Anchoring:** Always enters/exits at **Center Slot (C)** = coordinate `200`.
*   **Inner Bank:** 20 units from center (at 180 or 220).
*   **Outer Bank:** 20 units from center (at 220 or 180).
*   **Stroke:** `stroke-linecap="butt"` for clean edge termination.

### 5.2 River Curve Paths
Rivers use **Quadratic Bézier curves** (`Q`) with control point at the corner.

| Curve Direction | Water Path | Inner Bank | Outer Bank |
| :--- | :--- | :--- | :--- |
| **N → W** | `M200 0 Q 200 200 0 200` | `M180 0 Q 180 180 0 180` | `M220 0 Q 220 220 0 220` |
| **N → E** | `M200 0 Q 200 200 400 200` | `M180 0 Q 180 180 400 180` | `M220 0 Q 220 220 400 220` |
| **S → W** | `M200 400 Q 200 200 0 200` | `M180 400 Q 180 220 0 220` | `M220 400 Q 220 180 0 180` |
| **S → E** | `M200 400 Q 200 200 400 200` | `M180 400 Q 180 220 400 220` | `M220 400 Q 220 180 400 180` |
| **W → N** | `M0 200 Q 200 200 200 0` | `M0 180 Q 180 180 180 0` | `M0 220 Q 220 220 220 0` |
| **W → S** | `M0 200 Q 200 200 200 400` | `M0 180 Q 180 180 180 400` | `M0 220 Q 220 220 220 400` |
| **E → N** | `M400 200 Q 200 200 200 0` | `M400 180 Q 180 180 180 0` | `M400 220 Q 220 220 220 0` |
| **E → S** | `M400 200 Q 200 200 200 400` | `M400 180 Q 180 180 180 400` | `M400 220 Q 220 220 220 400` |

### 5.3 Straight River Paths

| Direction | Water Path | Bank 1 | Bank 2 |
| :--- | :--- | :--- | :--- |
| **N → S** | `M200 0 L200 400` | `M180 0 L180 400` | `M220 0 L220 400` |
| **W → E** | `M0 200 L400 200` | `M0 180 L400 180` | `M0 220 L400 220` |

> **Note:** The paths shown are canonical reference forms. Actual SVGs may use Cubic Bézier curves (`C`) for visual meandering while maintaining the same edge termination coordinates (200 for water, 180/220 for banks).

### 5.4 River Bank Coordinates Reference
For curves, the banks pass through predictable midpoints:

| Curve | Inner Bank Midpoint | Outer Bank Midpoint |
| :--- | :--- | :--- |
| **N ↔ W** | ~(127, 127) | ~(165, 165) |
| **N ↔ E** | ~(273, 127) | ~(235, 165) |
| **S ↔ W** | ~(127, 273) | ~(165, 235) |
| **S ↔ E** | ~(273, 273) | ~(235, 235) |

**These midpoints are critical for forest-river touching (see Section 6.3).**

### 5.5 Grassland Pockets Flanking Rivers

When a river arm enters a tile and grassland slots flank it (e.g., S_LEFT and S_RIGHT with S_CENTER being river), the grassland pockets need to be aesthetically pleasing while remaining topologically correct.

**Solution: River-Hugging Pockets**

Extend grassland pockets along the river banks up toward the lake/river interior, while keeping them pinched at the tile corners where forest edges meet.

**Key Measurements:**
| River Direction | Bank Lines | Lake Intersection |
|-----------------|------------|-------------------|
| North | x = 180, 220 | y = 143.4 |
| South | x = 180, 220 | y = 256.6 |
| West | y = 180, 220 | x = 143.4 |
| East | y = 180, 220 | x = 256.6 |

**South River Arm Pockets:**
```xml
<!-- SW pocket (S_RIGHT slot) -->
<path d="M2 400 L180 400 L180 256.6 Q 100 280 2 400 Z" fill="url(#grassPattern)"/>

<!-- SE pocket (S_LEFT slot) -->
<path d="M398 400 L220 400 L220 256.6 Q 300 280 398 400 Z" fill="url(#grassPattern)"/>
```

**North River Arm Pockets:**
```xml
<!-- NW pocket -->
<path d="M2 0 L180 0 L180 143.4 Q 100 120 2 0 Z" fill="url(#grassPattern)"/>

<!-- NE pocket -->
<path d="M398 0 L220 0 L220 143.4 Q 300 120 398 0 Z" fill="url(#grassPattern)"/>
```

**West River Arm Pockets:**
```xml
<!-- NW pocket -->
<path d="M0 2 L0 180 L143.4 180 Q 120 100 0 2 Z" fill="url(#grassPattern)"/>

<!-- SW pocket -->
<path d="M0 398 L0 220 L143.4 220 Q 120 300 0 398 Z" fill="url(#grassPattern)"/>
```

**East River Arm Pockets:**
```xml
<!-- NE pocket -->
<path d="M400 2 L400 180 L256.6 180 Q 280 100 400 2 Z" fill="url(#grassPattern)"/>

<!-- SE pocket -->
<path d="M400 398 L400 220 L256.6 220 Q 280 300 400 398 Z" fill="url(#grassPattern)"/>
```

**Forest Borders (optional stroke):**
```xml
<!-- SW forest border -->
<path d="M2 400 Q 100 280 180 256.6" fill="none" stroke="#2c6e38" stroke-width="4"/>

<!-- SE forest border -->
<path d="M398 400 Q 300 280 220 256.6" fill="none" stroke="#2c6e38" stroke-width="4"/>
```

**When to Use This Technique:**
| Scenario | Technique |
|----------|-----------|
| River flanked by same terrain on both sides | Not needed (terrain connects across) |
| River flanked by grassland, adjacent edges are forest | **Use this technique** |
| River flanked by forest | Forest follows river banks naturally |

---

## 6. Forest-River Interaction

### 6.1 Forest Touching River (Three Grassland Pockets)
When a connected forest (2 edges) needs to touch a river to create three isolated grassland pockets, the forest must curve inward to meet the river's **outer bank** at its midpoint.

**Example: Forest E+S touching River N→W**
```xml
<!-- Forest curves through (165, 165) - the outer bank midpoint -->
<path d="M400 2 L400 400 L2 400 Q 80 280 165 165 Q 280 80 400 2 Z" 
      fill="url(#forestPattern)" />
```

This creates:
1. **NW Inner Corner** (N_LEFT + W_RIGHT) - inside the river curve
2. **NE Pocket** (N_RIGHT only) - between river outer bank and forest
3. **SW Pocket** (W_LEFT only) - between river outer bank and forest

### 6.2 Forest NOT Touching River (Two Grassland Areas)
When forest doesn't need to touch the river, use a simple diagonal curve:
```xml
<!-- Forest curves inward but doesn't reach river -->
<path d="M400 2 L400 400 L2 400 Q 220 220 400 2 Z" 
      fill="url(#forestPattern)" />
```

This creates only TWO grassland areas (inner corner + outer field connected).

### 6.3 Connected vs Disconnected Forests

**Connected Forest (W+S) - Creates ONE forest feature:**
- Use forest as base layer
- Carve grass bays on N and E edges
- Forest visually connects at the SW corner

**Disconnected Forests (W and S separate) - Creates TWO forest features:**
- Use grass as base layer
- Draw each forest cap separately
- Caps curve inward but do NOT meet at corner
- Visible gap/grass at SW corner

---

## 7. Lake Implementation Guide

### 7.1 Lake Specifications
*   **Lake Radius:** 50-60 units (typical: 60).
*   **Lake Center:** `(200, 200)` for centered lakes.
*   **Fill:** `#4fa4d6` (same as river).
*   **Stroke:** `#1e88e5`, width 3.

### 7.2 The "Rivers Under Lake" Rule
To prevent visible seams between river arms and the lake body, follow this strict rendering order:

1.  **River Arms:** Draw paths extending from the edge **all the way to the lake center** (`200, 200`).
2.  **Forest Caps:** Draw forests.
3.  **Lake Body:** Draw the circle on top of the river arms and forest tips.

**Correct Implementation:**
```xml
<!-- 1. RIVER ARMS (extend INTO lake center) -->
<path d="M200 0 L200 200" stroke="#4fa4d6" stroke-width="40" stroke-linecap="butt" />
<path d="M0 200 L200 200" stroke="#4fa4d6" stroke-width="40" stroke-linecap="butt" />
<path d="M200 400 L200 200" stroke="#4fa4d6" stroke-width="40" stroke-linecap="butt" />

<!-- 2. FOREST CAPS (if any) -->
<path d="M2 400 L398 400 Q 200 120 2 400 Z" fill="url(#forestPattern)" />

<!-- 3. LAKE (drawn on top, covers arm endpoints and forest tips) -->
<circle cx="200" cy="200" r="60" fill="#4fa4d6" />

<!-- 4. BANKS (connected paths with arcs around lake) -->
<!-- See Section 7.3: Bank Path Construction -->
```

**Incorrect (causes seams):**
```xml
<!-- DON'T DO THIS - arms stop at lake edge -->
<path d="M200 0 L200 140" stroke="#4fa4d6" stroke-width="40" />
<path d="M0 200 L140 200" stroke="#4fa4d6" stroke-width="40" />
<circle cx="200" cy="200" r="60" fill="#4fa4d6" />
<!-- Results in visible seam lines where arm meets lake -->
```

### 7.3 Lake Bank Path Construction (Calculated Intersections)

Banks should be drawn as **continuous paths** that:
1. Start at tile edge
2. Run parallel to river arm
3. Connect to lake shore via **arc segments**
4. Follow lake circumference between arms
5. Continue to next arm or tile edge

**Geometry Reference:**
For lake radius `r=60` and river half-width `20`:
- Bank intersection with lake circle: `sqrt(60² - 20²) ≈ 56.57`
- Intersection coordinates from center: `200 ± 56.57 ≈ 143.4 or 256.6`

**Arc Direction Reference:**
- `A 60 60 0 0 0` = Counter-clockwise arc (for left/bottom quadrants)
- `A 60 60 0 0 1` = Clockwise arc (for right/top quadrants)

**Bank Direction Reference Table:**
| Bank Direction | Path Start | Intersection Point | Arc Destination |
| :--- | :--- | :--- | :--- |
| **North-West** | `M180 0` | `L180 143.4` | `A 60 60 0 0 0 143.4 180` |
| **North-East** | `M220 0` | `L220 143.4` | `A 60 60 0 0 1 256.6 180` |
| **West-North** | `M0 180` | `L143.4 180` | `A 60 60 0 0 1 180 143.4` |
| **West-South** | `M0 220` | `L143.4 220` | `A 60 60 0 0 0 180 256.6` |
| **South-West** | `M180 400` | `L180 256.6` | `A 60 60 0 0 1 143.4 220` |
| **South-East** | `M220 400` | `L220 256.6` | `A 60 60 0 0 0 256.6 220` |

**Three Arms (N + W + S) - Bank Paths:**
```xml
<!-- Northwest quadrant bank (bounds NW grass pocket) -->
<path d="M180 0 L180 143.4 A 60 60 0 0 0 143.4 180 L0 180"
      fill="none" stroke="#1e88e5" stroke-width="2" />

<!-- Southwest quadrant bank (bounds SW grass pocket) -->
<path d="M0 220 L143.4 220 A 60 60 0 0 0 180 256.6 L180 400"
      fill="none" stroke="#1e88e5" stroke-width="2" />

<!-- East side bank (bounds large E grass field, wraps around east of lake) -->
<path d="M220 0 L220 143.4 A 60 60 0 0 1 220 256.6 L220 400"
      fill="none" stroke="#1e88e5" stroke-width="2" />
```

**Four Arms (N + E + S + W) - Bank Paths:**
```xml
<!-- NW corner bank -->
<path d="M180 0 L180 143.4 A 60 60 0 0 0 143.4 180 L0 180"
      fill="none" stroke="#1e88e5" stroke-width="2" />

<!-- NE corner bank -->
<path d="M220 0 L220 143.4 A 60 60 0 0 1 256.6 180 L400 180"
      fill="none" stroke="#1e88e5" stroke-width="2" />

<!-- SE corner bank -->
<path d="M400 220 L256.6 220 A 60 60 0 0 1 220 256.6 L220 400"
      fill="none" stroke="#1e88e5" stroke-width="2" />

<!-- SW corner bank -->
<path d="M0 220 L143.4 220 A 60 60 0 0 0 180 256.6 L180 400"
      fill="none" stroke="#1e88e5" stroke-width="2" />
```

**Two Arms (W + E) - Bank Paths:**
```xml
<!-- North field bank (straight line across top of lake) -->
<path d="M0 180 L143.4 180 A 60 60 0 0 1 256.6 180 L400 180"
      fill="none" stroke="#1e88e5" stroke-width="2" />

<!-- South field bank (straight line across bottom of lake) -->
<path d="M0 220 L143.4 220 A 60 60 0 0 0 256.6 220 L400 220"
      fill="none" stroke="#1e88e5" stroke-width="2" />
```

### 7.5 Complete Lake Template

This template shows the correct rendering order with rivers extending to lake center.

**Three Arms (N + W + S) - Complete Example:**
```xml
<!-- 1. BASE LAYER -->
<rect width="400" height="400" fill="url(#grassPattern)" />

<!-- 2. RIVER ARMS (extend to center, drawn FIRST) -->
<path d="M200 0 L200 200" stroke="#4fa4d6" stroke-width="40" stroke-linecap="butt" />
<path d="M0 200 L200 200" stroke="#4fa4d6" stroke-width="40" stroke-linecap="butt" />
<path d="M200 400 L200 200" stroke="#4fa4d6" stroke-width="40" stroke-linecap="butt" />

<!-- 3. LAKE (drawn on top, covers seams) -->
<circle cx="200" cy="200" r="60" fill="#4fa4d6" />

<!-- 4. BANKS (continuous paths with arcs) -->
<!-- NW quadrant -->
<path d="M180 0 L180 143.4 A 60 60 0 0 0 143.4 180 L0 180"
      fill="none" stroke="#1e88e5" stroke-width="2" />
<!-- SW quadrant -->
<path d="M0 220 L143.4 220 A 60 60 0 0 0 180 256.6 L180 400"
      fill="none" stroke="#1e88e5" stroke-width="2" />
<!-- E side (wraps around) -->
<path d="M220 0 L220 143.4 A 60 60 0 0 1 220 256.6 L220 400"
      fill="none" stroke="#1e88e5" stroke-width="2" />

<!-- 5. ASSETS (in safe zones) -->
<!-- Fish in lake center -->
<g transform="translate(200, 200) rotate(30) scale(0.8)">
  <path d="M-15 0 Q0 -10 15 0 Q0 10 -15 0 M15 0 L20 -5 M15 0 L20 5"
        fill="#ff7043" stroke="#bf360c" stroke-width="2" />
</g>

<!-- Animal in E grassland (safe distance from edge) -->
<g transform="translate(300, 200) scale(1.2)">
  <!-- Animal asset here -->
</g>
```

### 7.6 Lake with Forest Cap (Correct Layering)
When a forest cap touches a lake, the forest curves inward to meet the lake edge. **Crucial:** The Lake Circle must be drawn **AFTER** the forest path so the blue stroke is on top of the green forest, ensuring a perfect water edge.

**Example: Lake (W+E arms) with South Forest Cap:**
```xml
<!-- 1. Grass base -->
<rect width="400" height="400" fill="url(#grassPattern)" />

<!-- 2. River Arms (Extend to center) -->
<path d="M0 200 L200 200" stroke="#4fa4d6" stroke-width="40" stroke-linecap="butt" />
<path d="M400 200 L200 200" stroke="#4fa4d6" stroke-width="40" stroke-linecap="butt" />

<!-- 3. South Forest Cap (Curves to touch lake bottom at 200,260) -->
<path d="M2 400 L398 400 Q 200 120 2 400 Z"
      fill="url(#forestPattern)" stroke="#2c6e38" stroke-width="4" />

<!-- 4. Lake (On Top - masks seams and covers forest tip) -->
<circle cx="200" cy="200" r="60" fill="#4fa4d6" stroke="#1e88e5" stroke-width="3" />

<!-- 5. Banks -->
<path d="M0 180 L143.4 180 A 60 60 0 0 1 256.6 180 L400 180"
      fill="none" stroke="#1e88e5" stroke-width="2" />
<path d="M0 220 L143.4 220 A 60 60 0 0 0 256.6 220 L400 220"
      fill="none" stroke="#1e88e5" stroke-width="2" />
```

### 7.7 Grassland Pockets Created by Lakes
Lakes with multiple arms create isolated grassland pockets between the arms:

| Configuration | Grassland Pockets |
| :--- | :--- |
| **2 arms (W + E)** | N field (N_LEFT + N_CENTER + N_RIGHT), S field (may be divided by forest) |
| **3 arms (N + W + S)** | E field (large), NW corner, SW corner |
| **4 arms (N + E + S + W)** | NE corner, SE corner, SW corner, NW corner |

---

## 8. Fish Ownership Rules

### 8.1 Critical Rule: Fish Belong to Water Feature

**LAKE TILES (has_lake: true):**
- Fish belong to the **LAKE** feature
- River arm segments have `fish: 0`
- All fish are placed visually INSIDE the lake circle

**RIVER-ONLY TILES (no lake):**
- Fish belong to the **RIVER_SEGMENT** feature
- Fish are placed along the river path (curves or straights)

### 8.2 Fish Placement in Lakes
Place fish inside the lake circle, distributed naturally:
```xml
<!-- Single fish (centered) -->
<g transform="translate(200, 200) scale(0.8)">
  <path d="M-15 0 Q0 -10 15 0 Q0 10 -15 0 M15 0 L20 -5 M15 0 L20 5" 
        fill="#ff7043" stroke="#bf360c" stroke-width="2" />
</g>

<!-- Multiple fish (distributed) -->
<g transform="translate(180, 185) scale(0.7)">
  <path d="M-15 0 Q0 -10 15 0 Q0 10 -15 0 M15 0 L20 -5 M15 0 L20 5" fill="#ff7043" stroke="#bf360c" stroke-width="2" />
</g>
<g transform="translate(210, 210) scale(0.7) rotate(30)">
  <path d="M-15 0 Q0 -10 15 0 Q0 10 -15 0 M15 0 L20 -5 M15 0 L20 5" fill="#ff7043" stroke="#bf360c" stroke-width="2" />
</g>
<g transform="translate(220, 180) scale(0.7) rotate(-20)">
  <path d="M-15 0 Q0 -10 15 0 Q0 10 -15 0 M15 0 L20 -5 M15 0 L20 5" fill="#ff7043" stroke="#bf360c" stroke-width="2" />
</g>
```

### 8.3 Fish Placement in Rivers
Place fish along the river curve, rotated to follow the flow:
```xml
<!-- Fish in river curve (rotated to follow flow) -->
<g transform="translate(135, 135) rotate(45) scale(0.8)">
  <path d="M-15 0 Q0 -10 15 0 Q0 10 -15 0 M15 0 L20 -5 M15 0 L20 5" 
        fill="#ff7043" stroke="#bf360c" stroke-width="2" />
</g>
```

### 8.4 YAML Specification Examples

**Lake tile with fish:**
```yaml
has_lake: true
features:
  - id: 0
    type: RIVER_SEGMENT
    note: "West arm"
    connects: [W_CENTER]
    assets:
      fish: 0  # No fish in arm
  - id: 1
    type: RIVER_SEGMENT
    note: "East arm"
    connects: [E_CENTER]
    assets:
      fish: 0  # No fish in arm
  - id: 2
    type: LAKE
    note: "Lake center"
    connects: [CENTER]
    assets:
      fish: 3  # All fish in lake
```

**River-only tile with fish:**
```yaml
features:
  - id: 0
    type: RIVER_SEGMENT
    note: "River curve N->W"
    connects: [N_CENTER, W_CENTER]
    assets:
      fish: 1  # Fish in river
```

---

## 9. Asset Positioning Guidelines

### 9.1 Safe Zone Margins

Assets (animals, special items) placed too close to tile edges look cramped and may visually overlap with adjacent tiles or debug markers.

**Minimum Edge Margins:**
- **Animals:** Keep at least **60 units** from any tile edge
- **Large animals (Mammoth, Aurochs):** Keep at least **80 units** from edges due to their size
- **Fish in lakes:** Center within lake circle, offset slightly for visual interest
- **Menhirs:** Can be closer to edges (40 units minimum) as they're stationary landmarks

**Safe Zone Diagram:**
```
┌─────────────────────────────────────┐
│          DANGER ZONE (0-60)         │
│  ┌─────────────────────────────┐    │
│  │                             │    │
│  │       SAFE ZONE             │    │
│  │       (60-340)              │    │
│  │                             │    │
│  │   Place animals here        │    │
│  │                             │    │
│  └─────────────────────────────┘    │
│                                     │
└─────────────────────────────────────┘
```

**Coordinate Ranges:**
- X safe range: `60 - 340`
- Y safe range: `60 - 340`
- Center of safe zone: `200, 200`

### 9.2 Positioning by Grassland Pocket Type

**Large Field (multiple slots):**
- Position animal near center of the field
- Account for water features when calculating center
- Example: East field on NWS lake tile → position around `(300, 200)` not `(350, 200)`

**Corner Pocket (2 slots, e.g., NW corner):**
- Position toward pocket center: `(60-80, 60-80)` for NW
- Scale down animal if needed to fit

**Narrow Strip:**
- Center animal along the strip's long axis
- May need to reduce scale

### 9.3 Examples

**Good positioning:**
```xml
<!-- Aurochs in East field of NWS lake tile -->
<g transform="translate(290, 200) scale(1.2)">
  <!-- Aurochs asset -->
</g>
```

**Bad positioning (too close to edge):**
```xml
<!-- DON'T DO THIS -->
<g transform="translate(350, 200) scale(1.3)">
  <!-- Aurochs extends beyond tile or crowds edge -->
</g>
```

---

## 10. Asset Definitions

### 10.1 Menhir
```xml
<g transform="translate(X, Y)">
   <path d="M0 0 L20 -40 L40 0 L30 10 L10 10 Z" fill="#90a4ae" stroke="#546e7a" stroke-width="2" />
   <path d="M20 -40 L25 0" stroke="#546e7a" stroke-width="1" opacity="0.5" />
</g>
```

### 10.2 Fish
```xml
<g transform="translate(X, Y) scale(0.8)">
  <path d="M-15 0 Q0 -10 15 0 Q0 10 -15 0 M15 0 L20 -5 M15 0 L20 5" 
        fill="#ff7043" stroke="#bf360c" stroke-width="2" />
</g>
```

### 10.3 Deer
```xml
<g transform="translate(X, Y) scale(1.0)">
    <path d="M10 35 L10 50 L15 50 L18 38" fill="none" stroke="#5d4037" stroke-width="2" stroke-linecap="round"/>
    <path d="M35 35 L35 50 L40 50 L38 38" fill="none" stroke="#5d4037" stroke-width="2" stroke-linecap="round"/>
    <path d="M10 35 Q10 20 25 20 Q40 20 40 35 Q40 45 25 45 Q10 45 10 35" 
          fill="#a1887f" stroke="#5d4037" stroke-width="1"/>
    <path d="M35 25 Q35 10 30 10 L38 10 L35 25" fill="#a1887f" stroke="#5d4037" stroke-width="1"/>
    <path d="M38 10 L42 12 L38 14" fill="#a1887f" stroke="#5d4037" stroke-width="1"/>
    <path d="M32 10 L30 0 M32 10 L36 2" stroke="#3e2723" stroke-width="1.5" fill="none"/>
</g>
```

### 10.4 Tiger
```xml
<g transform="translate(X, Y) scale(1.1)">
    <path d="M10 35 L10 50 L15 50 L18 38" fill="none" stroke="#e65100" stroke-width="2" stroke-linecap="round"/>
    <path d="M35 35 L35 50 L40 50 L38 38" fill="none" stroke="#e65100" stroke-width="2" stroke-linecap="round"/>
    <path d="M10 35 Q10 20 25 20 Q40 20 40 35 Q40 45 25 45 Q10 45 10 35" 
          fill="#ff9800" stroke="#e65100" stroke-width="1"/>
    <path d="M15 22 L18 30 M22 20 L25 32 M30 21 L32 30" stroke="#3e2723" stroke-width="2" fill="none" />
    <path d="M35 25 Q35 10 30 10 L38 10 L42 15 L35 25" fill="#ff9800" stroke="#e65100" stroke-width="1"/>
    <path d="M42 15 L45 18 L40 18" fill="#fff" stroke="#e65100" stroke-width="1"/>
</g>
```

### 10.5 Aurochs

**Color Palette - Dark Brown/Black:**
| Part | Fill | Stroke |
|------|------|--------|
| Body | `#2d1f1a` | `#1a0f0a` |
| Eye | `#4a3728` | — |
| Horns | — | `#1a0f0a` (base), `#3d2d24` (highlight) |

```xml
<g transform="translate(X, Y) scale(1.2)">
   <!-- Body - Dark Brown/Black -->
   <path d="M10 20 Q20 5 40 5 Q60 5 70 20 L70 40 L60 40 L60 30 L50 30 L50 40 L20 40 L20 30 L10 30 Z"
         fill="#2d1f1a" stroke="#1a0f0a" stroke-width="1" />
   <!-- Eye -->
   <circle cx="15" cy="18" r="2" fill="#4a3728" />
   <!-- Horns - Dark with subtle highlight -->
   <path d="M15 18 L8 8 M15 18 L22 8" stroke="#1a0f0a" stroke-width="3" stroke-linecap="round" />
   <path d="M15 18 L10 11 M15 18 L20 11" stroke="#3d2d24" stroke-width="2" stroke-linecap="round" />
</g>
```

### 10.6 Mammoth

**Color Palette - Warm Tan/Sandy Brown:**
| Part | Fill | Stroke |
|------|------|--------|
| Body | `#c4a574` | `#8b7355` |
| Head | `#c4a574` | `#8b7355` |
| Tusks | — | `#f5f5dc` (cream/ivory) |
| Eye | `#3e2723` | — |

```xml
<g transform="translate(X, Y) scale(1.2)">
   <!-- Body - Warm Tan/Sandy Brown -->
   <path d="M-20 0 Q-20 -25 10 -20 Q30 -15 25 10 L25 25 L15 25 L15 15 L5 15 L5 25 L-5 25 L-5 15 L-15 10 Z"
         fill="#c4a574" stroke="#8b7355" stroke-width="1.5" />
   <!-- Head/Tusk -->
   <circle cx="-18" cy="-5" r="10" fill="#c4a574" stroke="#8b7355" stroke-width="1" />
   <path d="M-20 -2 Q-10 10 -5 -10" fill="none" stroke="#f5f5dc" stroke-width="2.5" />
   <circle cx="-22" cy="-7" r="1.5" fill="#3e2723" />
</g>
```

### 10.7 Mushrooms

Classic toadstool mushroom with red cap and white spots (Amanita muscaria inspired).

**Color Palette:**
| Part | Fill | Stroke |
|------|------|--------|
| Stem | `#d7ccc8` (warm gray) | `#8d6e63` (brown) |
| Cap | `#c62828` (red) | `#b71c1c` (dark red) |
| Spots | `#ffcdd2` (pink/white) | none |

**Dimensions:**
| Part | Measurement |
|------|-------------|
| Stem width | 6 units (±3 from center) |
| Stem height | 10-15 units |
| Cap rx | 8-12 units |
| Cap ry | 6-8 units |
| Spot radius | 1-2 units |

**Single Mushroom Template:**
```xml
<g transform="translate(X, Y)" filter="url(#dropShadow)">
    <!-- Stem -->
    <path d="M-3 0 L-3 15 L3 15 L3 0 Z"
          fill="#d7ccc8" stroke="#8d6e63" stroke-width="1" />

    <!-- Cap -->
    <ellipse cx="0" cy="-2" rx="12" ry="8"
             fill="#c62828" stroke="#b71c1c" stroke-width="1" />

    <!-- Spots -->
    <circle cx="-5" cy="-4" r="2" fill="#ffcdd2" />
    <circle cx="4" cy="-1" r="1.5" fill="#ffcdd2" />
    <circle cx="0" cy="-6" r="1" fill="#ffcdd2" />
</g>
```

**Size Variations:**
| Size | Stem Height | Cap rx/ry | Notes |
|------|-------------|-----------|-------|
| Large | 15 | 12/8 | Primary mushroom |
| Medium | 12 | 10/7 | Secondary |
| Small | 10 | 8/6 | Accent/background |

**Positioning Rules:**
- **Terrain:** Forest only
- **Safe zone:** 60-340 range for both X and Y
- **Spacing:** Minimum 40 units between mushrooms
- **Clustering:** Group 2-3 mushrooms loosely for natural appearance

**Example: 3 Mushrooms in Forest:**
```xml
<!-- Mushroom 1 (Large) -->
<g transform="translate(80, 280)" filter="url(#dropShadow)">
    <path d="M-3 0 L-3 15 L3 15 L3 0 Z" fill="#d7ccc8" stroke="#8d6e63" stroke-width="1" />
    <ellipse cx="0" cy="-2" rx="12" ry="8" fill="#c62828" stroke="#b71c1c" stroke-width="1" />
    <circle cx="-5" cy="-4" r="2" fill="#ffcdd2" />
    <circle cx="4" cy="-1" r="1.5" fill="#ffcdd2" />
    <circle cx="0" cy="-6" r="1" fill="#ffcdd2" />
</g>

<!-- Mushroom 2 (Medium) -->
<g transform="translate(140, 330)" filter="url(#dropShadow)">
    <path d="M-3 0 L-3 12 L3 12 L3 0 Z" fill="#d7ccc8" stroke="#8d6e63" stroke-width="1" />
    <ellipse cx="0" cy="-2" rx="10" ry="7" fill="#c62828" stroke="#b71c1c" stroke-width="1" />
    <circle cx="-4" cy="-3" r="1.5" fill="#ffcdd2" />
    <circle cx="3" cy="-1" r="1.5" fill="#ffcdd2" />
</g>

<!-- Mushroom 3 (Small) -->
<g transform="translate(200, 310)" filter="url(#dropShadow)">
    <path d="M-2 0 L-2 10 L2 10 L2 0 Z" fill="#d7ccc8" stroke="#8d6e63" stroke-width="1" />
    <ellipse cx="0" cy="-1" rx="8" ry="6" fill="#c62828" stroke="#b71c1c" stroke-width="1" />
    <circle cx="-3" cy="-2" r="1" fill="#ffcdd2" />
    <circle cx="2" cy="0" r="1" fill="#ffcdd2" />
</g>
```

---

## 11. Special Assets (Menhir Deck)

### 11.1 Wildfire
```xml
<g transform="translate(200, 200)">
  <!-- Glow -->
  <defs>
    <radialGradient id="fireGlow" cx="50%" cy="50%" r="50%">
      <stop offset="0%" stop-color="#ffeb3b" stop-opacity="0.8" />
      <stop offset="50%" stop-color="#ff9800" stop-opacity="0.6" />
      <stop offset="100%" stop-color="#ff5722" stop-opacity="0" />
    </radialGradient>
  </defs>
  <circle cx="0" cy="0" r="100" fill="url(#fireGlow)" />
  <!-- Central flame -->
  <path d="M0 40 Q-15 20 -10 0 Q-20 -20 0 -50 Q20 -20 10 0 Q15 20 0 40 Z" fill="#ff5722" />
  <path d="M0 30 Q-8 15 -5 0 Q-10 -15 0 -35 Q10 -15 5 0 Q8 15 0 30 Z" fill="#ff9800" />
  <path d="M0 20 Q-4 10 0 -20 Q4 10 0 20 Z" fill="#ffeb3b" />
</g>
```

### 11.2 Hunting Trap
```xml
<g transform="translate(200, 140)">
  <!-- Pit -->
  <ellipse cx="0" cy="0" rx="40" ry="25" fill="#5d4037" stroke="#3e2723" stroke-width="2" />
  <ellipse cx="0" cy="0" rx="30" ry="18" fill="#3e2723" />
  <!-- Stakes -->
  <path d="M-15 -5 L-15 10 L-12 -5 Z" fill="#8d6e63" stroke="#5d4037" stroke-width="1" />
  <path d="M0 -8 L0 8 L3 -8 Z" fill="#8d6e63" stroke="#5d4037" stroke-width="1" />
  <path d="M15 -5 L15 10 L12 -5 Z" fill="#8d6e63" stroke="#5d4037" stroke-width="1" />
</g>
```

### 11.3 Raft
```xml
<g transform="translate(X, Y)">
  <!-- Logs -->
  <path d="M0 -15 L40 -15" stroke="#8d6e63" stroke-width="8" stroke-linecap="round" />
  <path d="M0 0 L40 0" stroke="#8d6e63" stroke-width="8" stroke-linecap="round" />
  <path d="M0 15 L40 15" stroke="#8d6e63" stroke-width="8" stroke-linecap="round" />
  <!-- Binding -->
  <path d="M10 -20 L10 20 M30 -20 L30 20" stroke="#5d4037" stroke-width="2" />
  <!-- Pole -->
  <path d="M20 -25 L20 -50" stroke="#5d4037" stroke-width="3" stroke-linecap="round" />
</g>
```

### 11.4 Logboat
```xml
<g transform="translate(X, Y)">
  <!-- Hull -->
  <path d="M-25 -8 Q-30 0 -25 8 L25 8 Q30 0 25 -8 Z" fill="#6d4c41" stroke="#4e342e" stroke-width="2" />
  <!-- Interior -->
  <path d="M-18 -4 Q-22 0 -18 4 L18 4 Q22 0 18 -4 Z" fill="#8d6e63" />
  <!-- Paddle -->
  <path d="M0 -12 L0 12" stroke="#5d4037" stroke-width="2" />
  <ellipse cx="0" cy="14" rx="4" ry="6" fill="#5d4037" />
</g>
```

---

## 12. Debug & Notation Layer

Include a semi-transparent debug group with labeled circles at all 12 anchor points.

**Color coding:**
- **Black text/stroke:** Grassland slots
- **White text/stroke:** Forest slots  
- **Blue fill:** River slots
```xml
<g font-family="Courier New, monospace" font-size="10" font-weight="bold" text-anchor="middle" opacity="0.9">
    <!-- NORTH EDGE -->
    <g transform="translate(0, 25)">
        <text x="67" y="0" fill="black">N_L</text> 
        <circle cx="67" cy="-15" r="4" fill="none" stroke="black" stroke-width="2"/> 
        <text x="200" y="0" fill="black">N_C</text> 
        <circle cx="200" cy="-15" r="4" fill="#4fa4d6" stroke="black" stroke-width="2"/> 
        <text x="333" y="0" fill="black">N_R</text> 
        <circle cx="333" cy="-15" r="4" fill="none" stroke="black" stroke-width="2"/> 
    </g>
    <!-- ... repeat for E, S, W edges ... -->
</g>
```

---

## 13. Template Code
```xml
<svg width="400" height="400" viewBox="0 0 400 400" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <!-- Grass Texture -->
    <pattern id="grassPattern" width="100" height="100" patternUnits="userSpaceOnUse">
      <rect width="100" height="100" fill="#e4d96f" />
      <circle cx="20" cy="20" r="2" fill="#afb42b" opacity="0.5" />
      <circle cx="70" cy="80" r="3" fill="#afb42b" opacity="0.5" />
    </pattern>
    <!-- Forest Texture -->
    <pattern id="forestPattern" width="50" height="50" patternUnits="userSpaceOnUse">
      <rect width="50" height="50" fill="#2e7d32" />
      <circle cx="25" cy="25" r="15" fill="#1b5e20" opacity="0.3" />
    </pattern>
  </defs>

  <!-- 1. BASE LAYER -->
  <rect width="400" height="400" fill="url(#grassPattern)" />

  <!-- 2. RIVER ARMS (Water) -->
  <!-- Paths extending to center (200, 200) -->

  <!-- 3. FOREST CAPS -->
  <!-- Paths for forests -->

  <!-- 4. LAKE BODY (Water) -->
  <circle cx="200" cy="200" r="60" fill="#4fa4d6" stroke="none" />

  <!-- 5. BANKS / STROKES -->
  <!-- Paths outlining water features -->

  <!-- 6. ASSETS -->
  <!-- Menhirs, animals, fish -->

  <!-- 7. DEBUG LAYER -->
  <g font-family="Courier New, monospace" font-size="10" font-weight="bold" text-anchor="middle" opacity="0.9">
     <!-- 12-slot markers -->
  </g>

  <!-- 8. ID & BORDER -->
  <text x="395" y="395" font-family="Arial" font-size="8" text-anchor="end" fill="#000" opacity="0.5">TILE_ID</text>
  <rect width="400" height="400" fill="none" stroke="#333" stroke-width="4" />
</svg>
```

---

## Appendix A: Common Patterns Quick Reference

### A.1 Single Forest Cap (South)
```xml
<!-- Grass base, forest cap on S edge pinched at corners -->
<rect width="400" height="400" fill="url(#grassPattern)" />
<path d="M2 400 L398 400 Q 200 220 2 400 Z" fill="url(#forestPattern)" stroke="#2c6e38" stroke-width="4" />
```

### A.2 Connected Forest (W+S) with Grass Bays
```xml
<!-- Forest base, carve N and E grass bays -->
<rect width="400" height="400" fill="url(#forestPattern)" />
<path d="M0 0 L398 0 Q 200 220 0 0 Z" fill="url(#grassPattern)" />  <!-- N bay -->
<path d="M400 2 L400 398 Q 180 200 400 2 Z" fill="url(#grassPattern)" />  <!-- E bay -->
```

### A.3 Disconnected Forest Caps (W and S)
```xml
<!-- Grass base, two separate forest caps -->
<rect width="400" height="400" fill="url(#grassPattern)" />
<path d="M0 2 L0 398 Q 80 200 0 2 Z" fill="url(#forestPattern)" />  <!-- W cap -->
<path d="M2 400 L398 400 Q 200 320 2 400 Z" fill="url(#forestPattern)" />  <!-- S cap -->
```

### A.4 River Curve N→W
```xml
<path d="M200 0 Q 200 200 0 200" fill="none" stroke="#4fa4d6" stroke-width="40" stroke-linecap="butt" />
<path d="M180 0 Q 180 180 0 180" fill="none" stroke="#1e88e5" stroke-width="2" />
<path d="M220 0 Q 220 220 0 220" fill="none" stroke="#1e88e5" stroke-width="2" />
```

### A.5 Lake with Two Arms (W and E)
```xml
<circle cx="200" cy="200" r="60" fill="#4fa4d6" stroke="#1e88e5" stroke-width="3" />
<path d="M0 200 L140 200" fill="none" stroke="#4fa4d6" stroke-width="40" />
<path d="M0 180 L140 180" fill="none" stroke="#1e88e5" stroke-width="2" />
<path d="M0 220 L140 220" fill="none" stroke="#1e88e5" stroke-width="2" />
<path d="M400 200 L260 200" fill="none" stroke="#4fa4d6" stroke-width="40" />
<path d="M400 180 L260 180" fill="none" stroke="#1e88e5" stroke-width="2" />
<path d="M400 220 L260 220" fill="none" stroke="#1e88e5" stroke-width="2" />
```

### A.6 Lake with Three Arms (N + W + S)
```xml
<circle cx="200" cy="200" r="60" fill="#4fa4d6" stroke="#1e88e5" stroke-width="3" />
<!-- North arm -->
<path d="M200 0 L200 140" fill="none" stroke="#4fa4d6" stroke-width="40" />
<path d="M180 0 L180 140" fill="none" stroke="#1e88e5" stroke-width="2" />
<path d="M220 0 L220 140" fill="none" stroke="#1e88e5" stroke-width="2" />
<!-- West arm -->
<path d="M0 200 L140 200" fill="none" stroke="#4fa4d6" stroke-width="40" />
<path d="M0 180 L140 180" fill="none" stroke="#1e88e5" stroke-width="2" />
<path d="M0 220 L140 220" fill="none" stroke="#1e88e5" stroke-width="2" />
<!-- South arm -->
<path d="M200 400 L200 260" fill="none" stroke="#4fa4d6" stroke-width="40" />
<path d="M180 400 L180 260" fill="none" stroke="#1e88e5" stroke-width="2" />
<path d="M220 400 L220 260" fill="none" stroke="#1e88e5" stroke-width="2" />
```
