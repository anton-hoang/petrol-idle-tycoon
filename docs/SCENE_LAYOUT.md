# Gas Empire — Scene Layout, Scale Standard & Master Palette (`docs/SCENE_LAYOUT.md`)

This document is the canonical visual reference for the vertical portrait main world of **Gas Empire: Idle Tycoon**. All ground tiles, buildings, vehicles, pedestrians, and environmental props adhere to these dimensions, layers, and colors.

---

## 1. Grid & Object Scale Table (`1 tile = 16×16 px`)

| Category | Tile Footprint | Pixel Dimensions | Visual Notes |
|---|---|---|---|
| **Pedestrian / Staff Chibi** | `1 × 2` tiles | `16 × 32 px` | 2-tile tall silhouette with 1px `#252130` outline |
| **Bicycle / Motorbike** | `2 × 1.3` tiles | `30–32 × 20–22 px` | Compact 2-tile length along boulevard |
| **Car / Taxi / VIP** | `3–4 × 1.7` tiles | `52–62 × 28 px` | Consistent road lane proportion |
| **Small Truck / City Bus** | `5–5.5 × 2.3` tiles | `80–88 × 36–38 px` | Heavy road traffic & ambient city bus |
| **Village House (Band 2)** | `5 × 4` tiles | `80 × 64 px` | 4 distinct variants (terracotta, tin, attic, veranda) |
| **Tube House (Band 7)** | `3–4 × 4–5.5` tiles | `48–64 × 64–88 px` | Varied heights, low-contrast pastel tones |
| **Player Gas Station (Focal)** | `~14 × 9` tiles | `224 × 144 px` | **~60% of 360–380px viewport width**, centered on `X = 336` |
| **Rival Gas Station** | `~14 × 9` tiles | `224 × 144 px` | Same scale rules, red-gold brand, aligned across crosswalk |

---

## 2. World Coordinate Frame & 7 Vertical Bands (0% – 100%)

- **Total World Canvas:** `50 × 60` tiles (`800 × 960 px`), spanning `X = -120 .. +680`, `Y = -260 .. +700`.
- **Focal Vertical Axis:** `X = 336` (Player Station center `X = 344`, Rival Station center `X = 338`, Crosswalk & Village Gate leading straight onto the focal axis).
- **Responsive Portrait Framing (`9:16` to `9:20`):**
  - Default camera centers on `(336, 232)` with responsive zoom keeping visible width `~385–405 px` so **100% of Player Station and 100% of Rival Station fit horizontally without edge clipping** at every aspect ratio from `9:16` (`360×640`) through `9:20` (`360×800`).

| Band | Height % | World Y Range | Contents & Value Hierarchy |
|---|---|---|---|
| **1. Distant Sky & Hills** | `0–12%` | `-260 .. -145` | Dithered cool sky, slow drifting pixel clouds, misty layered hills, faint terraced rice (Lowest contrast, cool hue). |
| **2. Countryside Village** | `12–28%` | `-145 .. +8` | Curved dirt road leading eyes into `"LÀNG QUÊ"` gate, 4 distinct village houses, asymmetric coconut/areca/banana clusters, canal with glints, bamboo fence, gentle wind-rippled rice paddies. |
| **3. Sidewalk & Street Corner** | `28–38%` | `+8 .. +104` | Sidewalk café (low plastic stools), bánh mì / sugarcane food cart, utility poles with sagging tangled overhead wires, strolling pedestrians. |
| **4. Player Gas Station (Focal)** | `38–58%` | `+104 .. +250` | **Highest saturation & contrast**: Canopy, 4 pumps, tank, Mini-Mart, PriceTotem, stained concrete forecourt with crisp lane markings, 4-state Construction Sites for locked zones. |
| **5. Main Boulevard** | `58–66%` | `+250 .. +326` | 2-lane avenue with double yellow line, zebra crosswalk connecting both stations, manholes, oil slicks, puddles, bus stop, two-way ambient passing traffic (city bus, truck, motorbike, bicycle). |
| **6. Rival Gas Station** | `66–86%` | `+326 .. +518` | Full-width opposite-street competitor in contrasting Red-Gold palette, aligned across crosswalk. |
| **7. Tube Houses & Lotus Pond** | `86–100%` | `+518 .. +700` | Varied-height pastel Vietnamese tube houses, overhead street wires, hanging lanterns, serene lotus pond (low contrast beneath BottomSheet). |

---

## 3. Master 48-Color Palette & 3-Value Hierarchy

### Tier A — Distant & Background (16 colors, low contrast / cool-pastel)
- **Sky & Clouds (4):** `#95bed9`, `#b2d3e6`, `#d2e6f0`, `#eef5f2`
- **Misty Hills & Terraces (4):** `#6b9694`, `#7ea89a`, `#95ba9c`, `#aec7a2`
- **Hue-Shifted Grass Ramp (5):** `#a6c963` (sunlit yellow-green) → `#86b554` → `#669c4e` → `#4d824d` → `#36684f` (cool teal-green shade)
- **Pastel Tube Houses & Lotus (3):** `#d9b4b0`, `#c4cedb`, `#dfd2a8`

### Tier B — Midground, Streets & Terrain (16 colors, medium contrast)
- **Dirt Road & Soil (4):** `#cba97e`, `#b08d63`, `#91704d`, `#6f533a`
- **Sidewalk & Concrete (4):** `#d9cdb9`, `#c2b49f`, `#a19688`, `#7d7670`
- **Asphalt & Road Lines (4):** `#525766`, `#434857`, `#353947`, `#ece6d8`
- **Canal Water & Wood/Bamboo (4):** `#7cc2be`, `#589ea0`, `#9c663e`, `#78492c`

### Tier C — Focal Architecture, Blueprints & Shadows (16 colors, peak contrast)
- **Player Station Blue/Orange/White (5):** `#1d6fd6`, `#3898f2`, `#f27a24`, `#ffba38`, `#fff8e8`
- **Rival Station Red/Gold (4):** `#cc2b2b`, `#f04b3e`, `#f5c430`, `#ffe484`
- **Nature/Accent & Lotus Pink (3):** `#b86349`, `#3c593c`, `#e68aa2`
- **Blueprint, Outline & Unified 60° Shadow (4):** `#54d8f2`, `#58cf7a`, `#252130`, `#1c1a29`

---

## 4. Layering & Z-Index Stack (`StationView.tscn`)
1. `GroundLayer/SkyBackdrop` (`z = -3`): Band 1 sky gradient, hills, terraces, drifting clouds
2. `GroundLayer/GroundTerrainLayer` (`TileMapLayer`, `z = -2`): Autotiled 16×16 multi-variant terrain
3. `GroundLayer/GroundDecalLayer` (`TileMapLayer`, `z = -1`): Weeds, wildflowers, pebbles, leaves, cracks, oil, puddles, manholes
4. `GroundLayer/WorldBackgroundBuilder` (`z = 0`): Curved dirt road, canal ripples, animated rice waves, crosswalk, street props, utility wires, lower pastel houses & lotus pond
5. `GroundLayer/UnifiedShadowLayer` (`z = 1`): Consistent 60° cast shadows under all structures & props
6. `YSortWorld` (`y_sort_enabled = true`): Pumps, Tank, StoreCounter, PriceTotem, Vehicles, AmbientBoulevardTraffic, Staff, Pedestrians
7. `CanopyOverlay` (`z = 5`): Player canopy roof + LED strip
8. `ConstructionSites` (`z = 6`): 4-state data-driven construction plots (`LOCKED` / `AFFORDABLE` / `BUILDING` / `COMPLETE`)
9. `UpgradeAlerts` (`z = 11`): Max 2 compact corner pulse dots prioritized by ROI
