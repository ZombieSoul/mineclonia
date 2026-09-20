# Village Building Manifest

Auto-generated from the village/* blueprints in prefabs.lua.
Per building: footprint, per-node block counts, and orientation for
directional nodes (oak stairs have their facing baked per cell; the
whole blueprint rotates 0/90/180/270 at placement, which rotates the
facing with it). Beds are bottom+top pairs. This is the contract the
in-world generation is diffed against.

## small_house_1

- Footprint widths: [5, 7] (rotation-dependent)
- Y levels: [0, 1, 2, 3, 4, 5] (0 = floor)
- Total blueprint cells: 109

| Node | Count |
|------|-------|
| mcl_beds:bed_white_bottom | 1 |
| mcl_beds:bed_white_top | 1 |
| mcl_panes:pane_natural | 3 |
| mcl_stairs:stair_oak | 16 |
| mcl_torches:torch | 1 |
| mcl_trees:tree_oak | 14 |
| mcl_trees:wood_oak | 73 |

## small_house_2

- Footprint widths: [5, 7] (rotation-dependent)
- Y levels: [0, 1, 2, 3, 4, 5] (0 = floor)
- Total blueprint cells: 109

| Node | Count |
|------|-------|
| mcl_beds:bed_white_bottom | 1 |
| mcl_beds:bed_white_top | 1 |
| mcl_books:bookshelf | 1 |
| mcl_panes:pane_natural | 2 |
| mcl_stairs:stair_oak | 16 |
| mcl_torches:torch | 1 |
| mcl_trees:tree_oak | 14 |
| mcl_trees:wood_oak | 73 |

## medium_house

- Footprint widths: [7, 9] (rotation-dependent)
- Y levels: [0, 1, 2, 3, 4, 5, 6, 7] (0 = floor)
- Total blueprint cells: 222

| Node | Count |
|------|-------|
| mcl_beds:bed_white_bottom | 1 |
| mcl_books:bookshelf | 1 |
| mcl_core:stone_smooth | 1 |
| mcl_panes:pane_natural | 5 |
| mcl_stairs:stair_oak | 24 |
| mcl_torches:torch | 1 |
| mcl_trees:tree_oak | 36 |
| mcl_trees:wood_oak | 153 |

## butcher_shop

- Footprint widths: [5, 6, 7] (rotation-dependent)
- Y levels: [0, 1, 2, 3, 4, 5, 6] (0 = floor)
- Total blueprint cells: 119

| Node | Count |
|------|-------|
| mcl_chests:chest | 1 |
| mcl_core:cobble | 79 |
| mcl_core:stone_smooth | 1 |
| mcl_panes:pane_natural | 1 |
| mcl_smoker:smoker | 2 |
| mcl_stairs:stair_oak | 12 |
| mcl_torches:torch | 1 |
| mcl_trees:tree_oak | 16 |
| mcl_walls:cobble | 6 |

## library

- Footprint widths: [5, 7] (rotation-dependent)
- Y levels: [0, 1, 2, 3, 4, 5, 6] (0 = floor)
- Total blueprint cells: 121

| Node | Count |
|------|-------|
| mcl_books:bookshelf | 4 |
| mcl_chests:chest | 1 |
| mcl_lectern:lectern | 1 |
| mcl_panes:pane_natural | 2 |
| mcl_stairs:stair_oak | 14 |
| mcl_torches:torch | 1 |
| mcl_trees:tree_oak | 20 |
| mcl_trees:wood_oak | 78 |

## weaponsmith

- Footprint widths: [5, 6, 7] (rotation-dependent)
- Y levels: [0, 1, 2, 3, 4, 5] (0 = floor)
- Total blueprint cells: 101

| Node | Count |
|------|-------|
| mcl_chests:chest | 2 |
| mcl_core:cobble | 66 |
| mcl_core:lava_source | 1 |
| mcl_core:stone_smooth | 2 |
| mcl_furnaces:furnace | 1 |
| mcl_grindstone:grindstone | 1 |
| mcl_stairs:stair_oak | 12 |
| mcl_torches:torch | 1 |
| mcl_trees:tree_oak | 12 |
| mcl_walls:cobble | 3 |

## Placement

- One village per 3x3-chunk grid cell (anchor >= 28 blocks from the
  chunk edge; all buildings within anchor +/16).
- Per building, a random rotation 0/90/180/270 is applied at
  placement; stair facing and bed orientation rotate with it.
- The weaponsmith forge lava is capped by cobble at y3 so the
  mcl_fire lava-ignition ABM cannot burn the village down.
