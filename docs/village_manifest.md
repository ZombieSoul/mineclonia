# Villages: Mineclonia's own generator on the density engine

Villages are built by Mineclonia's `mcl_villages`, the classic generator,
vendored from upstream revision `0104c4cc73` with its algorithm files
unmodified and triggered by the engine's feature-zone scan. Nothing about a
village is authored in this port: site layout, terraforming, the schematic
set, paths, lamp posts, crop planting and villager activation are upstream's.

This replaces the hand-rolled blueprint generator that lived in
`density_mapgen` (`prefabs.lua`, `place_village`) until 2026-12-18. That
generator re-encoded eight of the same schematics as ASCII blueprints and was
the source of the defects reported against it (rotations, buildings a level
too deep, pads stepping over grades, dirt between crop rows, leftover blocks
at doors, malformed paths). The blueprints, their `.mts` copies and the
previous version of this file (a block inventory of those blueprints) are
gone with it.

## How a village comes to be

1. **Site** (`density_mapgen/init.lua`, zone `village`). A per-chunk feature
   zone: every third chunk in each direction is eligible (`chunk_grid_spacing
   = 3`), 70% of those roll. The engine's scan offers up to four candidates
   per chunk and rejects a column whose top surface is not in this chunk, has
   an overhang above it or water above it (`no_water_above`).
2. **Gate and hand-over** (`density_mapgen/mapgen.lua`, the `village` branch
   of the feature dispatch). The candidate's surface node must be in the
   generator's own ground list, and no recorded structure anchor may lie
   within 100 blocks. The dispatch then only records the site and queues it
   for the generator: `mcl_villages/request.lua` puts `{x, y, z, seed}` into
   an IPC key, the only channel out of the mapgen Lua state. The log line is
   `[MGDENSITY-GATE] scheduled village at (x,y,z)`. Each request gets a
   slot number of its own (reserved with an atomic compare-and-swap) and is
   written into that slot; the server thread takes the slots in order and
   stops at the first one not written yet.
3. **Build** (server thread, `mcl_villages/init.lua`). A globalstep drains the
   queue, emerges the surroundings of the site and runs upstream's pipeline
   once per blockseed: `create_site_plan_new` (layout, each building's own
   ground height), `terraform_new` (clearance and foundations),
   `place_schematics_new` (`core.place_schematic` per building, wall and
   node constructors, paths with stairs and lamp posts, removal of the
   `no_paths` markers). The result is stored under the blockseed; the log
   line is `[mcl_villages] built village with N structures around (x,y,z)
   (blockseed S)`.
4. **Activation** (upstream). A `mcl_villages:village_block` timer in the
   bell tower fires one second after the first player loads the area and
   spawns the iron golem, the cats and the villagers.

Trees are kept 40 blocks from village sites and ice spikes and boulders 100,
so nothing grows through the buildings. Every other overworld surface
structure and the village zone itself share one exclusion registry.

## Deviations from upstream (each marked `PORT`)

- **Trigger.** Upstream rolls one village per mapgen chunk from its
  `on_generated` hook; here the feature-zone scan decides and hands the site
  over IPC (`request.lua`, `surfaces.lua`).
- **Namespace.** `mcl_levelgen_shim` already owns the POI-registry half of
  `mcl_villages` that the mob AI queries; the mod extends that table instead
  of replacing it.
- **Biome names.** Upstream's material and crop tables are keyed by
  Minecraft biome names; ours are mapped onto the same keys (taiga,
  snowy tundra and mountains → spruce, jungle → jungle, desert → desert,
  savanna → acacia). Plains, forest and the other names match unchanged.
- **Wall nodes.** This tree's `mcl_walls` has no `*_short_pillar` variants;
  they are substituted with the plain pillar and `update_wall` derives the
  real connections.
- **Rotation.** Upstream passes `"random"`, which draws from the engine's
  global RNG; the rotation is drawn from the village's own PRNG so a blockseed
  always yields the same village.
- **Crop marker nodes** are registered without their tile textures: they
  never remain in the world.
- **Not vendored:** the newer levelgen-based generator (`pois.lua`,
  `schemgen.lua`, `lg_register.lua`), which is built on `mcl_levelgen`
  internals.
- The log line above is at `action` level (upstream logs at `info`).

The schematic set is upstream's, 37 files under `mcl_villages/schematics/`:
bell tower, well, six lamp posts, five houses, a chapel, two churches, a
library, a librarian's house, fifteen trades (blacksmith, butcher, fletcher,
tannery, mason, mill, tool smith, weapon smith, cartographer, ...), and
eight farms. `init.lua` is the list.

## Terrain defects the village audits could not see

The two village audits — structures against their schematics, light against
its rules — called a village exact whose tannery and librarian stood in a
lake (2026-12-19). Eye-level screenshots of the audited villages found it,
and following it up turned up three more defects in the terrain around the
villages. All four are fixed; each is now caught by a script that runs on
every test batch.

- **Snowy tundra was covered with snow blocks** (this port's biome data).
  Upstream's snowy plains and snowy taiga carry `mcl_core:dirt_with_grass_snow`
  (`mcl_biomes`: `IcePlains`, `ColdTaiga`); this port's biome put a full block
  of snow on dirt. The generator's `find_surface()` (upstream, unmodified)
  takes a full block of snow for a cover and returns the node below it. So
  every building on that ground stood one level lower than the snow around
  it, paths were cut into the snow, and on a shore the ground came to lie at
  the water line: two buildings of a shore village stood in the lake (one
  village of 13). The biome now has upstream's ground; the igloo and
  ice-spike zones and the igloo gate name the same node
  (`density_mapgen/init.lua`, `snow_ground`). The drowned village was
  regenerated with its record removed and rebuilt on the same site: 17
  structures, exact against their schematics, light exact, no water around
  any building. `check_village_water.lua` looks for water around every
  building since.

- **The per-column feature zones ignored their ground and biome filters**
  (engine, `mapgen_density.cpp`). A zone declares `surface_nodes` and
  `biomes`; the per-chunk mode applied both, the per-column mode applied
  neither, although `dimension.h` promises both for every zone. The tree
  zone had no ground list at all and the dispatch has no gate for ice spikes
  and boulders: of the 1,311 ice spikes the test world's log held, 999 were
  offered outside the snowy tundra (339 in the savanna, 163 in the taiga,
  146 in the plains, 78 in the desert), and 132 of 156 boulders outside the
  taiga; ice spikes stood under water and on cave floors. Both modes now use
  the same two gates. The tree zone names the ground of the biomes that carry trees;
  all three zones refuse water (`no_water_above`), as upstream's decorations
  do, which only place into air. `check_zone_hits.sh` audits every logged
  hit against the filters the engine registered.

- **Trees stood one to five nodes in the ground** (this port,
  `density_mapgen/mapgen.lua`). The dispatch shifted each tree down by a
  "trunk offset" it read from the schematic — with the node list in the
  wrong order (the engine hands out a schematic x fastest, then y from the
  bottom, then z; the code read it y first). The offset came from a
  scrambled column: 123 of 154 trees measured had their trunk below the
  ground. Every tree schematic has its trunk in the lowest row, and
  upstream's decoration puts that row on the ground node the heightmap
  names, centred, never over a node that is not air. The dispatch now does
  the same. `check_trees.sh` measures every logged tree.

- **Plants inside trees, trees inside huge mushrooms** (engine order and
  this port). The engine places the decorations before the feature callback,
  upstream registers its trees before its grasses and ferns: a tall grass or
  fern that stood on a tree's ground ended up in the trunk (4 of 163 trees),
  and a tree placed into a huge mushroom left holes in both (2 of 163). The
  dispatch now clears the plants in the lowest rows of the cells the tree
  fills and leaves a mushroom whole. The cells come from `tree_mask.lua`,
  checked against the engine's own placement for every tree schematic and
  all four rotations (`validate_tree_mask.sh`).

Left as it is, visible in the same screenshots and simpler than upstream:
the snow layer upstream puts on the snowy ground (`node_dust`), ice on the
water of the snowy plains (`IcePlains`: `node_water_top`), and the ocean
variants of the biomes: lake floors here keep the land biome's ground
instead of gravel or sand.

## What the engine had to learn

Villages did not look right until eight engine problems were fixed, and one
race in this port's trigger. Each was found by auditing generated villages
cell by cell (the scripts under Verification) and confirmed by an A/B on the
same chunk.

- **A village that was scheduled was sometimes never built** (this mod's
  `request.lua`, port code). The mapgen thread advanced the request count
  before it stored the request; a server step that read in between consumed
  an empty slot and the site stayed without its village for good (the
  site's log line is written before the request exists). Seen once in
  twenty sites. The count is no longer what the server waits for: slots
  are taken in order until one is still empty.

- **Lighting ran before structures were placed** (`ed2de1070`). The density
  mapgen computed light inside `makeChunk`; structures placed afterwards kept
  the light of the terrain they replaced: carved ground around buildings read
  as dark shadow and torches lit nothing. Lighting now runs once, after the
  feature dispatch.
- **The sunlight pass did nothing** (`mapgen_density.cpp`). It started one
  node above the chunk, in the not-yet-generated block, and stopped at its
  first node. It now starts at the chunk's own top row. Air is no longer
  written pre-lit in dimensions with a sky, so caves and overhangs stay dark.
- **Chunk tops counted as ground** (`mapgen_density.cpp`). A hill that
  continues into the chunk above ended in a false surface on the chunk's top
  row: a line of grass, snow or coarse dirt buried at y = 47 + 80k, and
  flowers grown inside the hill. Heightmap, layering, decorations and zone
  ownership now look into the block above the chunk. (Old binary: 2,727 of
  3,441 columns in a test area carried a buried top; fixed binary: 0 of
  23,711.)
- **Light of generated neighbours went stale** (`servermap.cpp`). A chunk's
  generation writes into the generated blocks around it (tree canopies,
  structure blocks) and its top and bottom rows change what those blocks
  should see of the sky; nothing relit them. `finishBlockMake` now collects
  the affected blocks before the blit and relights them afterwards with the
  engine's own block repair: blocks whose nodes the generation changed,
  blocks below a chunk whose bottom row now shades or lights them, and the
  chunk's own top block when unlit nodes were written into the block above
  it. That last case is the common one in nature: a cactus or a two-block
  plant straddling the chunk boundary had its bottom node at 14 instead of
  15, permanently (A/B on a desert chunk: 7 cells before, 0 after, same
  cacti).
- **Sunlight stopped at unloaded blocks** (`voxelalgorithms.cpp`). When a
  node change opens or closes the sky, the engine walks the column below to
  add or remove sunlight; at a block that is not in memory the walk stopped
  without trace, and loading that block later did not repair it (the border
  check on load only compares neighbours, and a node one level below a sunlit
  one looks consistent). The walk now marks the border for re-check, and the
  border check applies the sunlight rule across block boundaries.
- **Light repaired at block load was thrown away** (`servermap.cpp`). When a
  block is loaded, the engine compares the light on its borders with the
  neighbours in memory and repairs what differs. `ServerMap::loadBlock`
  cleared the block's modified flag right after that check, so a repair
  lived only until the block was unloaded again, while the neighbour's
  "border checked" flag was saved all the same: the border was never checked
  again. This was the cause of the dark cells inside torch-lit rooms and
  under buildings that appeared after coming back to a village: a torch's
  light crosses into a block that was not in memory when the torch was
  placed, the first load of that block repaired exactly that, and the repair
  was discarded. Found by having the engine report every change of the
  stored light at single cells: right in memory after the first load, never
  handed to a block save, dark after the next load.
- **A node changed next to an unloaded block was never re-checked**
  (`voxelalgorithms.cpp`). A node update (a schematic placement, a node
  placed or dug) lights the changed nodes from the blocks in memory. A
  border is marked for a later check only when light tries to cross it into
  a block that is not in memory, so a node on the border of its block whose
  brighter neighbour was in the missing block got no mark and stayed dark.
  Node updates and schematic blits now mark the border whenever the block
  beyond is not in memory.
- **Light sources that do not let light through lit nothing** (`mapgen.cpp`).
  The mapgen's light spread skipped every node that does not let light
  through, which includes nodes that only emit: crying obsidian, sculk
  catalysts, magma blocks, redstone lamps. Mineclonia declares these without
  `paramtype = "light"` (upstream too) and stock Luanti's mapgen has the same
  gap; placed by hand, the same nodes do light their surroundings. An
  ancient city's shrine was a black hole of 683 cells (A/B on the same chunk,
  regenerated: 683 before, 0 after). They now light their neighbours at
  generation as they do in the game. An emitter also keeps brighter light
  already spread into it (a torch in sunlight stays sunlit); that removes
  the "one or two levels below" on light-source nodes the audits used to
  tolerate.

## Verification

Scripts in `mcp_server/` audit a generated village and the terrain around
it; `audit_village.sh BLOCKSEED` runs the three village audits, and
`check_zone_hits.sh`, `check_trees.sh` and `validate_tree_mask.sh` the
terrain ones.

- `verify_village.lua` rebuilds every structure the village recorded, by
  placing the same schematic through the same material substitution with the
  engine's own placement at each of the four rotations, and compares name and
  `param2` cell by cell with the world. Only legitimate rewrites are
  tolerated: wall connection variants, planted crops, removed markers and
  path edits.
- `check_village_water.lua` looks for water in the ring around every
  building, at floor level and above. The other two audits are exact for a
  drowned building, which is how one was missed.
- `check_village_light.lua` computes the day and night light of the whole
  village volume from the engine's rules and compares it with the stored
  light, with no tolerance: a node that emits light is judged like any other.
  It also runs on any box of the world (`audit_light_box.sh`).
- `check_zone_hits.sh` takes every feature-zone hit from the server log —
  the dispatch writes each one with the ground node the engine's gates
  judged it on and its biome — and checks it against the filters the engine
  registered for its zone (`core.get_dimension_def().feature_zones`), and,
  for zones that refuse water, against the column above it in the world.
- `check_trees.sh` takes every tree hit and reads the trunk: it must start
  at the ground node or one above it, and hold nothing but logs and leaves.

**Villages.** On the present build (2026-12-19, after the terrain fixes
below), nine villages generated on never-generated ground: 148 structures,
40,948 schematic cells — identical in name and `param2` 28,002, the same
node class 12,857 (wall connection variants, crops planted), rewritten by
the paths the generator cuts afterwards 89; `param2-diff = 0`,
`REALLY DIFFERENT = 0`, no leftover markers, the dispatch and the generator
agree on the ground list in all nine, no water around any of the 148
buildings, and day and night light exact in every volume after the blocks
were unloaded and loaded again. They stand on snow-covered grass (2), podzol
(2), sand (2), red sand, coarse dirt and grass, with 10 to 31 structures
each.

The same audits on the build before the zone-gate fix gave the same picture
for 13 villages (189 structures, 50,632 cells: 34,273 identical, 16,248
class-equal, 111 path-edits), and for the ten villages generated right after
the ground fixes (145 structures, 39,781 cells: 27,309 / 12,317 / 155): in
all, 32 villages, 482 structures and 131,361 cells without one real
difference.

**Terrain.** On the present build, 1,240 feature-zone hits in seven zones:
none on a ground its zone does not name, none in a biome its zone does not
name, none under water or under a roof. Ice spikes (21 hits) and boulders
(4) appear only in their biomes. Of the trees of the last batch (634 hits,
172 trees), none has its trunk below the ground and none holds a foreign
node in its trunk; before the fix 123 of 154 trees did. The tree cell list
matches the engine's placement for all 32 tree schematics and four
rotations.

**Engine test suites** on the same build: Catch2 23 of 23 (164,245
assertions); `TestVoxelAlgorithms` (4,176 comparisons across block borders)
and `TestMapgen` pass; of the 50 legacy modules 48 pass, the two failures
(`TestSAO` at teardown, `TestServerModManager` mod count) are older than
this work. Repeated later on 2026-12-19 on the build with the engine's
entity `get_dimension` fix (unrelated to villages): the same 23 of 23
(170,201 assertions) and the same 48 of 50.

One lesson from the strict light audit: the ten cells it first reported in
two volumes were brown mushrooms one level below daylight, all in terrain
that an earlier build had generated just outside the batches (the audit
volume is the structures' box plus 48 nodes). `repair_light.sh` fixed them;
a second audit was exact. Before blaming the engine for a few cells, check
where they lie.

The other lesson is the one this file keeps: two audits that compared
50,000 cells called a village exact while two of its buildings stood in a
lake, and none of the village audits saw ice spikes in the savanna or trees
in the ground. **Audit, then look** — and when looking finds something,
write the check that would have caught it and run it on every batch.

Eye-level screenshots of villages on the present build (taiga and snowy
tundra, day and night) show buildings seated on the ground, stairs at the
doors, clean crop rows, paths and lamp posts with upright lanterns, lit
pools at night and no dark halos.

## Known limits

- **Terrain generated before 2026-12-19 keeps what the old code made.**
  Nothing rewrites a generated chunk: it keeps the old light of an earlier
  build (`mcp_server/repair_light.sh BLOCKSEED`, or a box of six
  coordinates, relights it with the engine's block repair), ice spikes
  outside the snowy tundra and boulders outside the taiga, and trees one to
  five nodes in the ground with plants in their trunks. In the test world
  (`testworld_fresh`) every window generated up to batch 20 shows that
  state; the windows of batches 21 and 22 are clean. A fresh world is clean
  throughout.
- `Could not place <name>` in the server log is upstream's site planner
  leaving a building out of a crowded plan after 30 attempts. Nothing failed
  in the world; the village simply has one structure fewer.
- A site scheduled while the request race above existed may have no village
  and keeps none: its chunks are generated and are never scanned again.
  Ten such sites are known in the test world (`[MGDENSITY-GATE] scheduled
  village at …` with no `built village … around` line within 40 blocks).
- The exclusion registry lives in the mapgen Lua state, so it lasts one
  server session. A chunk regenerated next to an existing village can place
  a structure inside the 100-block margin.
- A village is recorded under its blockseed in mod storage. Regenerating its
  chunks does not rebuild it, and the record stays.
- The `mountains` biome is declared with `y_min = 80` while the overworld's
  surface stays below about 62, so it never is the surface biome: no villages
  on stone, and the `mountains → spruce` material mapping is inert.
- Villagers appear only after a player's first visit (upstream behaviour).
- Huge mushrooms grow, rarely, in the forest. Upstream has them in the
  mushroom fields only; here a tree is kept out of a mushroom's cells and
  out of the five nodes above it.
- The engine drops a whole layer of a schematic at random when the
  schematic carries a slice probability, the layers above moving one down
  (upstream places the same schematics the same way). The tree cell list is
  the complete schematic, so a plant may be cleared from a cell in which the
  tree then places nothing.
- The engine's lighting self-check and the light audit's rule for cells
  near side walls cannot see sunlight missing under a leaf beside sunlit
  columns.

## Testing notes

- **After editing a mapgen script, run
  `mcp_server/luacheck_undef.py <the script>` before starting a server.**
  The engine loads the mapgen script lazily: the first generated chunk runs
  it, and a name that was never declared is a Lua panic in the emerge thread
  that takes the whole server down (it happened once on 2026-12-19).
- Generate test windows only on never-generated ground: probe first (a node
  read `ignore` after `core.load_area`), note the server log's line count
  before the batch, and hand that line to `check_zone_hits.sh` and
  `check_trees.sh`. A window of 320 by 320 nodes is 2,250 blocks and takes
  about a minute.
- The world generates only within 31,007 nodes of the origin
  (`mapgen_limit`): an `emerge_area` beyond it generates nothing and calls
  nothing back.
- A tree schematic as `core.read_schematic` hands it out is ordered x
  fastest, then y from the lowest row up, then z (`tree_mask.lua`); a cell
  list computed from it is worth nothing until `validate_tree_mask.sh` has
  matched it to the engine's own placement.
- Blocks unload 29 seconds after their last use when no player is near. The
  audit scripts load what they read; anything that reads without loading sees
  `ignore`.
- `core.emerge_area` calls its callback once per block, not once per area,
  and all requests share one queue: a test that only needs "done" must wait
  for the last call (`calls_remaining == 0`), as the village scheduler does,
  and anything requested behind a large area waits for it.
- Test placements of schematics never go into the live world: an in-memory
  `VoxelManip` far outside the map is the oracle (see `verify_village.lua`).
  Its `get_data()` table is a copy: write it back before a placement, never
  after one, and read a fresh table to see what the engine placed.
