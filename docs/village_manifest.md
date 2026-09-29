# Village Building Manifest

The village/* blueprints in prefabs.lua are CONVERTED FROM MINECLONIA'S
OWN `mcl_villages` schematics (upstream
`mods/MAPGEN/mcl_villages/schematics/new_villages/*.mts`), the same
community-authored, freely licensed (WTFPL / CC) content our port
already ships under — NOT from Mojang's game files. Node names and
param2 are engine-native, so facings, corner stairs (inner/outer
variants), doors (with hinge variants), lanterns and wall
connection-variants carry over exactly as Mineclonia renders them.

Verified 2026-09-21: a freshly generated village at (2876, 29, 2876)
diffed cell-for-cell against these blueprints: 1670/1672 exact
(node name AND param2) across 11 structures at rotations 0/90/180/270,
ZERO param2 mismatches. The 2 differing cells are the pressure-plate
name alias (`mesecons_pressureplates:` in the schematic, canonical
`mcl_pressureplates:` here; same node). Fire = 0 (the village contains
no lava).

## small_house_1

- Mineclonia schematic: `new_villages/house_1_bed.mts`
- Footprint: 9x8 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3, 4, 5, 6] (0 = floor)
- Total blueprint cells: 142

| Node | Count |
|------|-------|
| mcl_beds:bed_red_bottom | 1 |
| mcl_beds:bed_red_top | 1 |
| mcl_core:cobble | 38 |
| mcl_core:glass | 4 |
| mcl_core:stonebrickcarved | 1 |
| mcl_doors:door_oak_b_1 | 1 |
| mcl_doors:door_oak_t_1 | 1 |
| mcl_flowerpots:flower_pot_oxeye_daisy | 1 |
| mcl_stairs:slab_cobble | 2 |
| mcl_stairs:slab_oak | 19 |
| mcl_stairs:slab_oak_top | 3 |
| mcl_stairs:stair_cobble | 7 |
| mcl_stairs:stair_cobble_outer | 2 |
| mcl_stairs:stair_oak | 2 |
| mcl_torches:torch | 2 |
| mcl_torches:torch_wall | 3 |
| mcl_trees:tree_oak | 12 |
| mcl_trees:wood_oak | 42 |

## small_house_2

- Mineclonia schematic: `new_villages/house_2_bed.mts`
- Footprint: 11x8 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3, 4, 5, 6] (0 = floor)
- Total blueprint cells: 206

| Node | Count |
|------|-------|
| mcl_beds:bed_pink_bottom | 1 |
| mcl_beds:bed_pink_top | 1 |
| mcl_beds:bed_red_bottom | 1 |
| mcl_beds:bed_red_top | 1 |
| mcl_core:cobble | 58 |
| mcl_core:glass | 6 |
| mcl_core:stonebrickcarved | 1 |
| mcl_doors:door_oak_b_2 | 1 |
| mcl_doors:door_oak_t_2 | 1 |
| mcl_flowerpots:flower_pot_blue_orchid | 3 |
| mcl_stairs:slab_oak_top | 30 |
| mcl_stairs:slab_stone_top | 1 |
| mcl_stairs:stair_cobble | 9 |
| mcl_stairs:stair_cobble_outer | 2 |
| mcl_torches:torch | 2 |
| mcl_torches:torch_wall | 3 |
| mcl_trees:tree_oak | 41 |
| mcl_trees:wood_oak | 42 |
| mcl_walls:cobble_12 | 1 |
| mcl_walls:cobble_6 | 1 |

## medium_house

- Mineclonia schematic: `new_villages/house_4_bed.mts`
- Footprint: 11x13 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9] (0 = floor)
- Total blueprint cells: 390

| Node | Count |
|------|-------|
| mcl_armor_stand:armor_stand | 1 |
| mcl_beds:bed_brown_bottom | 1 |
| mcl_beds:bed_brown_top | 1 |
| mcl_beds:bed_lime_bottom | 1 |
| mcl_beds:bed_lime_top | 1 |
| mcl_beds:bed_red_bottom | 1 |
| mcl_beds:bed_red_top | 1 |
| mcl_beds:bed_white_bottom | 1 |
| mcl_beds:bed_white_top | 1 |
| mcl_books:bookshelf | 1 |
| mcl_chests:chest_small | 1 |
| mcl_core:andesite_smooth | 34 |
| mcl_core:cobble | 159 |
| mcl_core:glass | 32 |
| mcl_core:stonebrick | 8 |
| mcl_core:stonebrickcarved | 1 |
| mcl_crafting_table:crafting_table | 1 |
| mcl_doors:door_oak_b_1 | 1 |
| mcl_doors:door_oak_t_1 | 1 |
| mcl_lanterns:lantern_ceiling | 2 |
| mcl_lanterns:lantern_floor | 1 |
| mcl_stairs:slab_oak_top | 29 |
| mcl_stairs:stair_andesite_smooth | 14 |
| mcl_stairs:stair_andesite_smooth_outer | 2 |
| mcl_stairs:stair_oak | 23 |
| mcl_stairs:stair_oak_outer | 8 |
| mcl_torches:torch | 4 |
| mcl_torches:torch_wall | 4 |
| mcl_trees:wood_oak | 55 |

## butcher_shop

- Mineclonia schematic: `new_villages/butcher.mts`
- Footprint: 8x14 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3, 4, 5, 6, 7, 8] (0 = floor)
- Total blueprint cells: 217

| Node | Count |
|------|-------|
| mcl_core:cobble | 70 |
| mcl_core:ladder | 5 |
| mcl_core:stonebrickcarved | 1 |
| mcl_doors:door_oak_b_1 | 1 |
| mcl_doors:door_oak_t_1 | 1 |
| mcl_doors:trapdoor_oak_open | 1 |
| mcl_fences:oak_fence | 15 |
| mcl_fences:oak_fence_gate | 1 |
| mcl_itemframes:frame | 7 |
| mcl_panes:bar_flat | 14 |
| mcl_panes:pane_natural_flat | 4 |
| mcl_pressureplates:pressure_plate_oak_off | 1 |
| mcl_smoker:smoker | 1 |
| mcl_stairs:slab_stone | 11 |
| mcl_stairs:stair_cobble | 5 |
| mcl_stairs:stair_cobble_outer | 2 |
| mcl_stairs:stair_oak | 30 |
| mcl_stairs:stair_oak_outer | 4 |
| mcl_torches:torch | 2 |
| mcl_torches:torch_wall | 4 |
| mcl_trees:tree_oak | 4 |
| mcl_trees:wood_oak | 33 |

## library

- Mineclonia schematic: `new_villages/library.mts`
- Footprint: 14x14 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3, 4, 5, 6] (0 = floor)
- Total blueprint cells: 392

| Node | Count |
|------|-------|
| mcl_books:bookshelf | 20 |
| mcl_core:cobble | 40 |
| mcl_core:glass | 100 |
| mcl_core:stonebrick | 61 |
| mcl_core:stonebrickcarved | 2 |
| mcl_doors:door_oak_b_1 | 1 |
| mcl_doors:door_oak_t_1 | 1 |
| mcl_fences:oak_fence | 1 |
| mcl_flowerpots:flower_pot_blue_orchid | 2 |
| mcl_flowerpots:flower_pot_tulip_pink | 1 |
| mcl_flowerpots:flower_pot_tulip_red | 1 |
| mcl_flowerpots:flower_pot_tulip_white | 1 |
| mcl_lanterns:lantern_ceiling | 1 |
| mcl_lanterns:lantern_floor | 3 |
| mcl_lectern:lectern | 1 |
| mcl_pressureplates:pressure_plate_oak_on | 1 |
| mcl_stairs:slab_oak | 31 |
| mcl_stairs:slab_oak_top | 3 |
| mcl_stairs:stair_oak | 15 |
| mcl_stairs:stair_stonebrick | 3 |
| mcl_stairs:stair_stonebrick_outer | 2 |
| mcl_torches:torch | 5 |
| mcl_torches:torch_wall | 1 |
| mcl_trees:wood_oak | 95 |

## weaponsmith

- Mineclonia schematic: `new_villages/weaponsmith.mts`
- Footprint: 11x9 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3, 4, 5] (0 = floor)
- Total blueprint cells: 227

| Node | Count |
|------|-------|
| mcl_anvils:anvil | 1 |
| mcl_chests:chest_small | 1 |
| mcl_colorblocks:hardened_clay | 14 |
| mcl_core:brick_block | 29 |
| mcl_core:cobble | 107 |
| mcl_core:stonebrickcarved | 11 |
| mcl_doors:door_oak_b_1 | 1 |
| mcl_doors:door_oak_t_1 | 1 |
| mcl_fences:oak_fence | 1 |
| mcl_furnaces:furnace | 1 |
| mcl_grindstone:grindstone | 1 |
| mcl_panes:pane_natural_flat | 6 |
| mcl_pressureplates:pressure_plate_oak_on | 1 |
| mcl_stairs:slab_stone_double | 2 |
| mcl_stairs:stair_cobble | 9 |
| mcl_stairs:stair_cobble_outer | 4 |
| mcl_stairs:stair_oak | 2 |
| mcl_stairs:stair_oak_inner | 1 |
| mcl_torches:torch_wall | 5 |
| mcl_trees:tree_oak | 6 |
| mcl_trees:wood_oak | 20 |
| mcl_walls:cobble_0 | 2 |
| mcl_walls:cobble_7 | 1 |

## well

- Mineclonia schematic: `new_villages/well.mts`
- Footprint: 6x6 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3, 4, 5, 6, 7] (0 = floor)
- Total blueprint cells: 82

| Node | Count |
|------|-------|
| mcl_core:gravel | 4 |
| mcl_core:stonebrick | 40 |
| mcl_core:water_source | 4 |
| mcl_fences:oak_fence | 1 |
| mcl_lanterns:lantern_ceiling | 1 |
| mcl_stairs:slab_oak | 12 |
| mcl_stairs:slab_oak_top | 4 |
| mcl_walls:stonebrick_0 | 12 |
| mcl_walls:stonebrick_15 | 4 |

## lamp_post

- Mineclonia schematic: `new_villages/lamp_1.mts`
- Footprint: 1x1 (rotation swaps width/depth)
- Y levels: [0, 1, 2, 3] (0 = floor)
- Total blueprint cells: 4

| Node | Count |
|------|-------|
| mcl_fences:oak_fence | 3 |
| mcl_lanterns:lantern_floor | 1 |

## Documented deviations (all mechanical, no design changes)

- `mcl_villages:no_paths` / `path_endpoint` cells -> skip (paths are
  drawn by our village layout code).
- Boundary air -> skip; only enclosed interior air is placed (flood
  fill from the schematic border).
- `mesecons_pressureplates:pressure_plate_oak_{on,off}` -> canonical
  `mcl_pressureplates:` name (alias, same node).

## Placement

- One village per grid cell; the C++ anchor scan keeps anchors >= 28
  blocks from the emerged-area edge, so no building is clipped.
- Offsets (anchor-relative): well (0,0), small houses (-14,-14) and
  (14,-13), medium house (-16,12), butcher (10,16), library (17,-1),
  weaponsmith (0,-16); lamps at (+/-8, +/-4). No footprint overlap.
- Per building, a random rotation 0/90/180/270 is applied at placement;
  ALL directional param2 (stairs incl. corner variants, beds, doors,
  lanterns, wall torches) rotates with it.


## Verification (2026-09-29, commit 12f166d0cf)

Every building is verified cell-exact against the engine itself: a
"purified oracle" places the same .mts at the same rotation into an
air-cleared cube near the village, and the placed building is diffed
against it (name + param2, positionally — no index math). Result at the
time of writing: 6/6 buildings at 100% match, param2 diffs = 0, for all
torches, doors (incl. hinge variants), beds, stairs and wall connections.

Two harness rules that matter when re-running this check:

- The oracle cube MUST be cleared to air before each placement. .mts
  templates mark unwanted cells prob=0 ("never place"), so sequential
  placements leave the previous file's blocks as ghosts and the diff
  fills with false mismatches. Keep the oracle spot clear of other
  structures (the village well corrupted one run).
- `core.read_schematic().data` order is z-outer, y-middle, x-inner —
  same as the .mts file. Positional oracle comparison avoids the index
  math entirely.

Known engine constraint this exposed: `place_schematic_on_vmanip`
writes the vm stores directly, while the emerge callback edits its own
`get_data()` snapshots and restores them at the end. Any vm-direct
placement therefore MUST record its box (see `record_schem_box` in
mapgen.lua) so the callback can merge it back before `set_data` —
otherwise the placement is silently erased. Table-based placements
(blueprints) are unaffected.

## Structure exclusion (commit 9f9da8ea24)

All overworld surface structures (villages, ruined portals, desert
temples/wells, igloos, shipwrecks) record their anchors in a shared
in-session registry and refuse to place within 100 blocks of any
recorded anchor, whichever places second. Villages also refuse within
100 of non-village structures (a portal that generated earlier is no
longer padded over). Trees (40), spikes/boulders (100) keep their
village-only checks. Limitation: the registry is per-server-session;
because zone candidates and rotations are seed-deterministic, a fresh
world reproduces the same exclusions, but a hand-edited area can
regenerate a layout the previous session excluded.

Test-placement hygiene: never run oracle/sandbox placements inside the
live world — a leftover test pile read exactly like a generation bug
(a "house" on the village well) and cost a full chunk-regen cycle.

## Site leveling (commit 9cc34ca982)

Building sites use the upstream "turnip" shape instead of flat pads:
terraced clearance above pad level, two biome-correct grass apron
layers at pad level widening outward (+2, +4), a tapering dirt root
below the apron that only fills air, and a dirt-then-stone pack under
the footprint. Farm and well sites get the same treatment; all site
clearance runs before any building placement (the farm's clearance
ring reaches the butcher's west wall, so ordering matters). Lamp posts
get a dirt/stone under-fill. On slopes this reads as grassy knolls
rather than dirt pedestals with sheer cut strips between them.

## Round mounds + ground-ring replacement (commit c4bcbb1ada)

Two pad artifacts fixed: (1) every village .mts outlines ALL of its
layers with `mcl_villages:no_paths` cells (plus one ground-level
`path_endpoint`); upstream deletes every instance with an LBM, so the
correct replacement is plain air — replacing them with a solid node
walls each building in at door height. The ground ring is restored to
the pad surface by a post-merge refill (pending_ground_rings): the blit
writes air into the vm, so the refill must run after the vm->table
merge or it reads stale state and the merge reinstates the trench.
(2) The
square air-only aprons looked like straight-edged shelves over grades;
site terraforming is now two-phase (round terraced clearance for all
sites, then round grass discs +2/+4 with an air-only tapering root and
the dirt-stone under-pack, then placements), so mounds read as round
knolls and later sites can't carve earlier ones.

## Plinth pads (commit c866afc243)

The buildings' foundation edges are lined with stair blocks in the
schematics — entrance steps for a 1-block plinth. The pad surface
therefore sits ONE BLOCK BELOW the schematic ground layer (cy): discs
at cy-1/cy-2, taper below that, paths/farm/lamp posts on the pad, and
the buildings on the plinth so each door sits up two rises (stair,
then floor edge) as authored. The no_paths ground ring at the schematic
ground layer is open air above the pad — no refill needed.

## Core grading + endpoint air (commit c7d2714ea4)

Phase 2.5 grades the entire village core (anchor +/-28) down to the pad
plane at cy-1 before any building places: columns whose surface pokes
above the pad are cut, so no strips or ridges remain between buildings
and every stair approach is uniform. path_endpoint markers map to air
(a solid node there read as one leftover block at the foot of the
entrance steps). The farm interior is all farmland with water channels
(no path rows between plots). Building foundations rebuild at cy over
the graded plane; verified 52/54 entrance stairs proud (the two covered
carry the library's own flower pots).
