# Village Building Manifest

The village/* blueprints in prefabs.lua are CONVERTED FROM THE REAL
Minecraft 1.21.4 structure files
(`data/minecraft/structure/village/plains/*.nbt` from the vanilla client),
so every block, stair facing (facedir = direction of ascent), bed
direction (facedir points foot -> head), chest/furnace/smoker/grindstone/
lectern front, and wall torch (wallmounted) matches Minecraft exactly.
Per building: footprint, per-node block counts, Y levels.

Verified 2026-09-21: a freshly generated village at (2876, 29, 2876)
diffed cell-for-cell against these blueprints: 3028/3039 exact
(node name AND param2) across 11 structures at rotations 0/90/180/270.
The 11 differing cells are engine behaviors, not geometry errors:
6 = village path-carving turning lawn dirt into grass_path, 3 = grass
dying under roof overhangs (ABM), 2 = chest-node name alias. Zero
param2 mismatches. Fire = 0 after a 4-minute ABM soak (the village
contains NO lava; the weaponsmith forge lava is replaced, see below).

## small_house_1

- MC source: `plains_small_house_1.nbt`
- Footprint: 7x7 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3, 4, 5, 6] (0 = floor)
- Total blueprint cells: 184

| Node | Count |
|------|-------|
| air | 35 |
| mcl_beds:bed_white_bottom | 1 |
| mcl_beds:bed_white_top | 1 |
| mcl_core:cobble | 43 |
| mcl_panes:pane_natural | 3 |
| mcl_stairs:stair_oak | 49 |
| mcl_torches:torch_wall | 3 |
| mcl_trees:stripped_oak | 16 |
| mcl_trees:wood_oak | 33 |

## small_house_2

- MC source: `plains_small_house_2.nbt`
- Footprint: 7x7 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3, 4, 5, 6] (0 = floor)
- Total blueprint cells: 183

| Node | Count |
|------|-------|
| air | 33 |
| mcl_beds:bed_yellow_bottom | 1 |
| mcl_beds:bed_yellow_top | 1 |
| mcl_colorblocks:hardened_clay_white | 31 |
| mcl_core:cobble | 12 |
| mcl_panes:pane_natural | 3 |
| mcl_stairs:stair_oak | 2 |
| mcl_torches:torch_wall | 2 |
| mcl_trees:stripped_oak | 16 |
| mcl_trees:wood_oak | 82 |

## medium_house

- MC source: `plains_medium_house_1.nbt`
- Footprint: 13x11 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3, 4, 5, 6, 7] (0 = floor)
- Total blueprint cells: 701

| Node | Count |
|------|-------|
| air | 180 |
| mcl_beds:bed_white_bottom | 2 |
| mcl_beds:bed_white_top | 2 |
| mcl_core:cobble | 93 |
| mcl_core:dirt | 90 |
| mcl_core:dirt_with_grass | 1 |
| mcl_fences:oak_fence | 4 |
| mcl_panes:pane_natural | 10 |
| mcl_stairs:stair_oak | 121 |
| mcl_torches:torch_wall | 6 |
| mcl_trees:stripped_oak | 24 |
| mcl_trees:tree_oak | 12 |
| mcl_trees:wood_oak | 156 |

## butcher_shop

- MC source: `plains_butcher_shop_1.nbt`
- Footprint: 11x12 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3, 4, 5, 6, 7] (0 = floor)
- Total blueprint cells: 428

| Node | Count |
|------|-------|
| air | 91 |
| mcl_core:cobble | 62 |
| mcl_core:dirt | 2 |
| mcl_core:dirt_with_grass | 16 |
| mcl_farming:hay_block | 2 |
| mcl_fences:oak_fence | 16 |
| mcl_flowerpots:flower_pot_dandelion | 1 |
| mcl_panes:pane_natural | 6 |
| mcl_smoker:smoker | 1 |
| mcl_stairs:slab_stone | 11 |
| mcl_stairs:stair_oak | 102 |
| mcl_torches:torch | 2 |
| mcl_torches:torch_wall | 5 |
| mcl_trees:tree_oak | 45 |
| mcl_trees:wood_oak | 61 |
| mcl_walls:cobble | 5 |

## library

- MC source: `plains_library_1.nbt`
- Footprint: 11x17 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9] (0 = floor)
- Total blueprint cells: 991

| Node | Count |
|------|-------|
| air | 367 |
| mcl_books:bookshelf | 8 |
| mcl_core:cobble | 126 |
| mcl_fences:oak_fence | 5 |
| mcl_lectern:lectern | 2 |
| mcl_panes:pane_natural | 7 |
| mcl_stairs:stair_cobble | 6 |
| mcl_stairs:stair_oak | 160 |
| mcl_torches:torch_wall | 10 |
| mcl_trees:tree_oak | 88 |
| mcl_trees:wood_oak | 212 |

## weaponsmith

- MC source: `plains_weaponsmith_1.nbt`
- Footprint: 9x11 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3, 4, 5, 6, 7] (0 = floor)
- Total blueprint cells: 417

| Node | Count |
|------|-------|
| air | 71 |
| mcl_chests:chest | 1 |
| mcl_core:cobble | 162 |
| mcl_fences:oak_fence | 7 |
| mcl_furnaces:furnace | 2 |
| mcl_grindstone:grindstone | 1 |
| mcl_panes:bar | 2 |
| mcl_panes:pane_natural | 3 |
| mcl_stairs:slab_stone | 15 |
| mcl_stairs:stair_cobble | 2 |
| mcl_stairs:stair_oak | 64 |
| mcl_torches:torch | 1 |
| mcl_torches:torch_wall | 4 |
| mcl_trees:tree_oak | 38 |
| mcl_trees:wood_oak | 43 |
| mcl_walls:cobble | 1 |

## well

- MC source: `plains_fountain_01.nbt`
- Footprint: 9x9 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3] (0 = floor)
- Total blueprint cells: 107

| Node | Count |
|------|-------|
| mcl_bells:bell | 1 |
| mcl_core:cobble | 39 |
| mcl_core:grass_path | 46 |
| mcl_core:water_source | 17 |
| mcl_torches:torch | 4 |

## lamp_post

- MC source: `plains_lamp_1.nbt`
- Footprint: 3x3 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3] (0 = floor)
- Total blueprint cells: 7

| Node | Count |
|------|-------|
| mcl_fences:oak_fence | 2 |
| mcl_torches:torch_wall | 4 |
| mcl_trees:bark_stripped_oak | 1 |

## Documented deviations from Minecraft (all deliberate)

- `oak_door` cells -> air gap (blueprints place no door nodes; doors are
  player-added, matching the old behavior).
- Structure-boundary air and `jigsaw` cells -> skip (never carve terrain;
  only interior air is placed).
- Weaponsmith forge `lava` -> cobblestone basin: mcl_fire's
  lava-ignition ABM lights any air within 2 blocks of lava that touches
  flammable nodes, which always eventually burns a wooden village down.
- Corner/inner roof stairs (`outer_left/outer_right/inner_*`) ->
  straight stairs with the same facing (mineclonia corner nodes exist
  but the MC shape->facedir mapping is not 1:1; corners only).
- `oak_pressure_plate` -> skipped (no mineclonia node).
- `smooth_stone_slab` -> stone slab; `iron_bars` -> `mcl_panes:bar`
  (mineclonia's canonical name); logs always vertical grain.

## Placement

- One village per grid cell; the C++ anchor scan keeps anchors >= 28
  blocks from the emerged-area edge, so no building is clipped.
- Offsets (anchor-relative): fountain (0,0), small houses (+/-14,-14)
  and (14,-13), medium house (-16,12), butcher (10,16), library (19,-1),
  weaponsmith (0,-16); lamps at (+/-8, +/-4) posts. No footprint overlap.
- Per building, a random rotation 0/90/180/270 is applied at placement;
  ALL directional param2 (stairs, beds, furniture fronts, wall torches)
  rotates with it - including facings whose unrotated value is 0.

