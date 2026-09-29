-- mapgen.lua: runs in the MAPGEN environment (separate Lua state).
-- Feature-placement callback: called once per chunk after terrain +
-- biome surface layering. The engine C++ pass already decided WHERE
-- features fire (deterministic, position-seeded); this callback decides
-- WHAT to place based on the biome at each hit position.

-- Load the blueprint system and prefab definitions. These must load
-- before any structure placement code below uses them.
local modpath = core.get_modpath(core.get_current_modname())
dofile(modpath .. "/blueprint.lua")
dofile(modpath .. "/prefabs.lua")
local blueprints = _G.blueprints

-- Schematic paths relative to mcl_core's mod directory. The .mts files
-- encode node names internally, so place_schematic_on_vmanip resolves
-- them at load time — no need to pass node names separately.
local S = {
	oak = {
		"/schematics/mcl_core_oak_v6.mts",
		"/schematics/mcl_core_oak_classic.mts",
	},
	oak_large = {
		"/schematics/mcl_core_oak_large_1.mts",
		"/schematics/mcl_core_oak_large_2.mts",
	},
	birch = {
		"/schematics/mcl_core_birch.mts",
		"/schematics/mcl_core_birch_tall.mts",
	},
	spruce = {
		"/schematics/mcl_core_spruce_1.mts",
		"/schematics/mcl_core_spruce_2.mts",
		"/schematics/mcl_core_spruce_3.mts",
		"/schematics/mcl_core_spruce_4.mts",
		"/schematics/mcl_core_spruce_5.mts",
	},
	jungle = {
		"/schematics/mcl_core_jungle_tree.mts",
		"/schematics/mcl_core_jungle_tree_2.mts",
		"/schematics/mcl_core_jungle_tree_3.mts",
	},
	acacia = {
		"/schematics/mcl_core_acacia_1.mts",
		"/schematics/mcl_core_acacia_2.mts",
		"/schematics/mcl_core_acacia_3.mts",
		"/schematics/mcl_core_acacia_4.mts",
		"/schematics/mcl_core_acacia_5.mts",
	},
	dark_oak = {
		"/schematics/mcl_core_dark_oak.mts",
	},
	swamp_oak = {
		"/schematics/mcl_core_oak_swamp.mts",
	},
}

-- Map biome name → { tree types, density multiplier }.
-- density is the fraction of C++ tree hits that actually place a tree.
-- The C++ fires at probability=0.04 per column (~256 hits/chunk); the
-- density multiplier scales that per biome to match Minecraft coverage:
--   forest/jungle: 1.0 (dense, ~10% tree cover)
--   taiga:         0.6 (moderate spruce forest)
--   plains:        0.08 (sparse — occasional oak)
--   snowy_tundra:  0.04 (very sparse)
--   savanna:       0.15 (sparse acacia)
--   swamp:         0.4 (moderate swamp oaks)
--   mushroom:      0.3 (mushroom "trees")
-- Missing entry = no trees (desert, beach, ocean, mountains, etc).
local biome_trees = {
	forest        = { trees = { "oak", "birch", "oak_large" }, density = 1.0 },
	plains        = { trees = { "oak" },                        density = 0.08 },
	taiga         = { trees = { "spruce" },                     density = 0.6 },
	snowy_tundra  = { trees = { "spruce" },                     density = 0.04 },
	jungle        = { trees = { "jungle", "oak" },              density = 1.0 },
	savanna       = { trees = { "acacia" },                     density = 0.15 },
	swamp         = { trees = { "swamp_oak" },                  density = 0.4 },
	mushroom      = { trees = { "oak" },                        density = 0.3 }, -- mushroom surrogate
}

-- place_schematic_on_vmanip needs the game root prepended to schem paths.
-- In the mapgen env, core.get_modpath is available, so use mcl_core's path.
local mcl_core_path = core.get_modpath("mcl_core")

-- Cache: schematic path → {trunk_offset_y, size_y}. The trunk offset is
-- the Y coordinate of the first trunk block in the schematic. Tree
-- schematics don't start their trunk at Y=0 — they have air/leaves below
-- it. We need to shift the placement position DOWN by this offset so the
-- trunk base sits flush on the ground surface.
local schem_offset_cache = {}

-- Resolve a tree-type name to a concrete schematic file path, picking
-- deterministically from the list using the hit's seed.
local function pick_schematic(tree_type, seed)
	local list = S[tree_type]
	if not list or #list == 0 then
		return nil
	end
	if #list == 1 then
		return mcl_core_path .. list[1]
	end
	-- Deterministic pick so the same position always gets the same tree.
	local pr = PseudoRandom(seed % 1000000)
	return mcl_core_path .. list[pr:next(1, #list)]
end

-- Get the trunk-base Y offset for a schematic path. Reads the schematic
-- once, scans for the first trunk block in the center column, and caches
-- the result. Returns the Y offset to subtract from the placement position.
local function get_schematic_offset_y(schem_path)
	if schem_offset_cache[schem_path] then
		return schem_offset_cache[schem_path]
	end
	local schem = core.read_schematic(schem_path, {})
	if not schem or not schem.size or not schem.data then
		schem_offset_cache[schem_path] = 0
		return 0
	end
	local sx, sy, sz = schem.size.x, schem.size.y, schem.size.z
	local cx, cz = math.floor(sx / 2), math.floor(sz / 2)
	-- Scan the center column top-to-bottom for the first trunk block.
	local offset = 0
	for y = 0, sy - 1 do
		local idx = (y * sz * sx + cz * sx + cx) + 1
		local node = schem.data[idx]
		local name = type(node) == "table" and node.name or tostring(node)
		if name and name:match("tree") then
			offset = y
			break
		end
	end
	schem_offset_cache[schem_path] = offset
	return offset
end

-- place_schematic_on_vmanip writes the vm's node/param2 stores directly,
-- but the emerge callback edits its own get_data() snapshots and restores
-- them at the end (vm:set_data / vm:set_param2_data) — which erases every
-- schematic write in the chunk. Each vm-direct placement records its
-- bounding box here; before the final set_data the callback merges the vm
-- stores back inside those boxes.
local pending_schem_boxes = {}
local schem_size_cache = {}
local function record_schem_box(pos, schem_path, rot, centered_xz)
	local size = schem_size_cache[schem_path]
	if not size then
		local schem = core.read_schematic(schem_path, {})
		size = (schem and schem.size) or { x = 1, y = 1, z = 1 }
		schem_size_cache[schem_path] = size
	end
	local sx, sz = size.x, size.z
	if rot == 90 or rot == 270 then sx, sz = sz, sx end
	local x0 = centered_xz and (pos.x - math.floor(sx / 2)) or pos.x
	local z0 = centered_xz and (pos.z - math.floor(sz / 2)) or pos.z
	table.insert(pending_schem_boxes, {
		x0, x0 + sx - 1,
		pos.y, pos.y + size.y - 1,
		z0, z0 + sz - 1,
	})
end

----------------------------------------------------------------------
-- Structure placement helpers
----------------------------------------------------------------------
local c_sandstone = core.get_content_id("mcl_core:sandstone")
local c_sand = core.get_content_id("mcl_core:sand")
local c_water = core.get_content_id("mcl_core:water_source")
local c_nether_brick = core.get_content_id("mcl_nether:nether_brick")
local c_netherrack = core.get_content_id("mcl_nether:netherrack")
local c_nether_lava = core.get_content_id("mcl_nether:nether_lava_source")
local c_glowstone = core.get_content_id("mcl_nether:glowstone")
local c_spawner = core.get_content_id("mcl_mobspawners:spawner")
local c_chest = core.get_content_id("mcl_chests:chest")
local c_tnt = core.get_content_id("mcl_tnt:tnt")
local c_obsidian = core.get_content_id("mcl_core:obsidian")
local c_stone = core.get_content_id("mcl_core:stone")
local c_stonebrick = core.get_content_id("mcl_core:stonebrick")
local c_stonebrick_mossy = core.get_content_id("mcl_core:stonebrickmossy")
local c_end_portal_frame = core.get_content_id("mcl_portals:end_portal_frame")
local c_end_portal_frame_eye = core.get_content_id("mcl_portals:end_portal_frame_eye")
local c_oak_wood = core.get_content_id("mcl_trees:tree_oak")
local c_oak_planks = core.get_content_id("mcl_trees:wood_oak")
local c_glass = core.get_content_id("mcl_core:glass")
local c_fence = core.get_content_id("mcl_fences:oak_fence")
local c_torch = core.get_content_id("mcl_torches:torch")
local c_bookshelf = core.get_content_id("mcl_books:bookshelf")
local c_rail = core.get_content_id("mcl_minecarts:rail")
local c_prismarine = core.get_content_id("mcl_ocean:prismarine")
local c_prismarine_dark = core.get_content_id("mcl_ocean:prismarine_dark")
local c_sea_lantern = core.get_content_id("mcl_ocean:sea_lantern")
local c_snowblock = core.get_content_id("mcl_core:snowblock")
local c_lava = core.get_content_id("mcl_core:lava_source")
local c_cobble = core.get_content_id("mcl_core:cobble")
local c_grass_path = core.get_content_id("mcl_core:grass_path")
local c_grass = core.get_content_id("mcl_core:dirt_with_grass")
local c_coarse_dirt = core.get_content_id("mcl_core:coarse_dirt")
local c_podzol = core.get_content_id("mcl_core:podzol")
local c_coalblock = core.get_content_id("mcl_core:stone_with_coal")
local c_deepslate = core.get_content_id("mcl_deepslate:deepslate")
local c_deepslate_reinf = core.get_content_id("mcl_deepslate:deepslate_reinforced")
local c_sculk = core.get_content_id("mcl_sculk:sculk")
local c_sculk_catalyst = core.get_content_id("mcl_sculk:catalyst")
local c_end_stone = core.get_content_id("mcl_end:end_stone")
local c_purpur = core.get_content_id("mcl_end:purpur_block")
local c_purpur_pillar = core.get_content_id("mcl_end:purpur_pillar")
local c_end_rod = core.get_content_id("mcl_end:end_rod")
local c_mossycobble = core.get_content_id("mcl_core:mossycobble")
local c_bone_block = core.get_content_id("mcl_core:bone_block")
local c_gravel = core.get_content_id("mcl_core:gravel")
local c_dark_oak_wood = core.get_content_id("mcl_trees:wood_dark_oak")
local c_dark_oak_log = core.get_content_id("mcl_trees:tree_dark_oak")
local c_spruce_log = core.get_content_id("mcl_trees:tree_spruce")
local c_blackstone = core.get_content_id("mcl_blackstone:blackstone")
local c_basalt = core.get_content_id("mcl_blackstone:basalt")
local c_copper_grate = core.get_content_id("mcl_copper:block_grate")
local c_trial_spawner = core.get_content_id("mcl_trial_spawners:trialspawner")
local c_nether_brick_fence = core.get_content_id("mcl_fences:nether_brick_fence")
local c_nether_wart = core.get_content_id("mcl_nether:nether_wart")
local c_soulsand = core.get_content_id("mcl_nether:soul_sand")
local c_soul_soil = core.get_content_id("mcl_blackstone:soul_soil")
local c_crimson_nylium = core.get_content_id("mcl_crimson:crimson_nylium")
local c_oak_fence = core.get_content_id("mcl_fences:oak_fence")
-- Village building materials
local c_oak_log = core.get_content_id("mcl_trees:tree_oak")
local c_stair_oak = core.get_content_id("mcl_stairs:stair_oak")
local c_glass_pane = core.get_content_id("mcl_panes:pane_natural")
local c_cobble_wall = core.get_content_id("mcl_walls:cobble")
local c_furnace = core.get_content_id("mcl_furnaces:furnace")
local c_smoker = core.get_content_id("mcl_smoker:smoker")
local c_grindstone = core.get_content_id("mcl_grindstone:grindstone")
local c_lectern = core.get_content_id("mcl_lectern:lectern")
local c_bed_white = core.get_content_id("mcl_beds:bed_white_bottom")
local c_cauldron = core.get_content_id("mcl_cauldrons:cauldron")
local c_composter = core.get_content_id("mcl_composters:composter")
local c_barrel = core.get_content_id("mcl_barrels:barrel_closed")
local c_stone_bricks = core.get_content_id("mcl_core:stonebrick")
local c_smooth_stone = core.get_content_id("mcl_core:stone_smooth")
-- Safe getter: returns CONTENT_IGNORE if node doesn't exist
local function safe_cid(name)
	local cid = core.get_content_id(name)
	return cid
end
local c_hay = core.get_content_id("mcl_farming:hay_block")
local c_wheat = core.get_content_id("mcl_farming:wheat")
local c_carrot = core.get_content_id("mcl_farming:carrot")
local c_farmland = core.get_content_id("mcl_farming:soil")
local c_bell = core.get_content_id("mcl_bells:bell")
local c_lantern = core.get_content_id("mcl_lanterns:lantern_floor")
local c_polished_blackstone = core.get_content_id("mcl_blackstone:blackstone_polished")
local c_blackstone_bricks = core.get_content_id("mcl_blackstone:blackstone_brick_polished")
local c_goldblock = core.get_content_id("mcl_core:goldblock")
local c_magma = core.get_content_id("mcl_nether:magma")
local c_crying_obsidian = core.get_content_id("mcl_core:crying_obsidian")

-- Shared structure-building helpers. Each builder gets a local set()/fill()
-- closure bound to the vmanip area+data so it can't accidentally write outside
-- the emerged region. These are reused by every place_* function below.
local function make_set(area, data)
	return function(x, y, z, cid)
		if area:containsp({x=x, y=y, z=z}) then
			data[area:index(x, y, z)] = cid
		end
	end
end
local function make_fill(area, data)
	return function(x1, y1, z1, x2, y2, z2, cid)
		for z = z1, z2 do
		for y = y1, y2 do
		for x = x1, x2 do
			if area:containsp({x=x, y=y, z=z}) then
				data[area:index(x, y, z)] = cid
			end
		end
		end
		end
	end
end


-- Place a nether fortress: a cross-shaped structure with corridors,
-- a central blaze spawner room, and nether brick architecture.
-- Size: ~24x24 footprint, 8 blocks tall.
-- ============================================================================
-- NETHER FORTRESS — multi-part procedural complex
-- Minecraft fortresses grow from a central 4-way crossing. Corridors extend
-- outward, occasionally interrupted by rooms (blaze spawner platforms, wart
-- gardens, staircases). We build a deterministic layout from the anchor using
-- a seeded PRNG so the same chunk always produces the same fortress.
-- ============================================================================
local function place_nether_fortress(vm, area, data, cx, cy, cz, seed)
	local pr = PseudoRandom((seed or 0) % 1000000)

	-- Phase 3: the fortress is composed from declarative blueprint pieces
	-- (fortress/hub, corridor, blaze_platform, wart_garden, dead_end) laid
	-- out by the same arm-growth logic as before. Pieces tile: corridors are
	-- 4-long segments; rotation 0 runs along X, 90 runs along Z.
	blueprints.place(vm, area, data, cx, cy, cz, "fortress/hub")

	local hub_r = 3
	local arm_len = 4 * pr:next(3, 5)  -- 12-20, tiled by 4-long segments
	for _, arm in ipairs({
		{dx=1,  dz=0,  rot=0},
		{dx=-1, dz=0,  rot=0},
		{dx=0,  dz=1,  rot=90},
		{dx=0,  dz=-1, rot=90},
	}) do
		-- Tile corridor segments from the hub doorway outward.
		local segments = arm_len / 4
		for i = 0, segments - 1 do
			local sx = cx + arm.dx * (hub_r + 2 + i * 4)
			local sz = cz + arm.dz * (hub_r + 2 + i * 4)
			blueprints.place(vm, area, data, sx, cy, sz,
				"fortress/corridor", arm.rot)
		end

		-- Endpoint structure past the last segment.
		local end_x = cx + arm.dx * (hub_r + arm_len)
		local end_z = cz + arm.dz * (hub_r + arm_len)
		local etype = pr:next(1, 4)
		if etype == 2 then
			blueprints.place(vm, area, data, end_x, cy, end_z,
				"fortress/wart_garden")
		elseif etype == 3 then
			blueprints.place(vm, area, data, end_x, cy, end_z,
				"fortress/dead_end")
		else
			-- blaze platform: the most common endpoint in MC
			blueprints.place(vm, area, data, end_x, cy, end_z,
				"fortress/blaze_platform")
		end
	end

	-- Upper level: staircase to an open-air bridge with fence rails,
	-- ending at a second blaze platform. Kept procedural (one-off shape).
	local NBF = core.get_content_id("mcl_fences:nether_brick_fence")
	local NB = core.get_content_id("mcl_nether:nether_brick")
	local GLOW = core.get_content_id("mcl_nether:glowstone")
	local set = make_set(area, data)
	local fill = make_fill(area, data)
	local AIR = core.CONTENT_AIR
	local stair_x = cx + 4
	for dy = 1, 6 do
		fill(stair_x, cy+dy, cz-1, stair_x, cy+dy, cz+1, NB)
		set(stair_x, cy+dy, cz, AIR)
	end
	local bridge_len = 14
	local bridge_y = cy + 6
	fill(stair_x+1, bridge_y, cz-1, stair_x+bridge_len, bridge_y, cz+1, NB)
	fill(stair_x+1, bridge_y+1, cz-1, stair_x+bridge_len, bridge_y+1, cz+1, AIR)
	for x = stair_x+1, stair_x+bridge_len do
		set(x, bridge_y+1, cz-2, NBF)
		set(x, bridge_y+1, cz+2, NBF)
		set(x, bridge_y, cz-2, NB)
		set(x, bridge_y, cz+2, NB)
	end
	blueprints.place(vm, area, data, stair_x + bridge_len, bridge_y, cz,
		"fortress/blaze_platform")
end

-- Desert temple: a pyramid of sandstone with a hidden chamber underneath
-- containing a loot chest and a TNT pressure-plate trap.

-- Ruined portal: a broken obsidian frame with crying stone and a few
-- magma/glowstone blocks. Appears scattered in any biome.

-- Igloo: a small snow dome with a hidden basement entrance.

-- Shipwreck: a broken wooden hull on the beach or underwater.
-- ============================================================================
-- SHIPWRECK — beached/sunken boat hull with broken deck
-- Minecraft shipwrecks are boat-shaped hulls (pointed bow + stern) lying on
-- their keel, with a deck and broken planks. We build a proper hull curve.
-- ============================================================================
local function place_shipwreck(vm, area, data, cx, cy, cz, seed)
	local set = make_set(area, data)
	local pr = PseudoRandom((seed or 0) % 1000000)
	local AIR = core.CONTENT_AIR
	local hull = (pr:next(1, 2) == 1) and c_oak_wood or c_dark_oak_wood
	local length = 16 + pr:next(0, 4)  -- 16-20 blocks long
	local beam = 4  -- max width (half-beam)
	-- Build the hull: pointed bow at +X, wide stern at -X
	for i = 0, length do
		-- hull width varies along length (narrow at bow, wide in middle)
		local frac = i / length
		local half_w = math.max(1, math.floor(beam * math.sin(frac * math.pi) + 0.5))
		-- hull bottom (curved up at the ends)
		local bottom_y = cy + math.floor(2 * math.abs(frac - 0.5))
		for dz = -half_w, half_w do
			-- hull planks (only the outer ring)
			if math.abs(dz) == half_w then
				for dy = 0, 3 do
					-- broken look: skip ~15% of planks
					if pr:next(1, 100) > 15 then
						set(cx + i, bottom_y + dy, cz + dz, hull)
					end
				end
			end
			-- deck (top of hull)
			if math.abs(dz) < half_w and pr:next(1, 100) > 25 then
				set(cx + i, bottom_y + 3, cz + dz, hull)
			end
		end
		-- mast (if midships and rolled a hit)
		if i == math.floor(length / 2) then
			for dy = 4, 9 do set(cx + i, bottom_y + dy, cz, hull) end
		end
	end
	-- loot chest in the hull
	set(cx + math.floor(length/2), cy + 1, cz, c_chest)
end

-- Stronghold: stone brick complex with an end portal room.
-- Placed underground via register_on_generated (not feature_zones).
local function place_stronghold(vm, area, data, cx, cy, cz)
	local function set(x, y, z, cid)
		if area:containsp({x=x, y=y, z=z}) then
			data[area:index(x, y, z)] = cid
		end
	end
	local function fill(x1, y1, z1, x2, y2, z2, cid)
		for z=z1,z2 do for y=y1,y2 do for x=x1,x2 do set(x,y,z,cid) end end end
	end

	-- Main corridor: 5 high, 3 wide, 16 long
	fill(cx-8, cy, cz-1, cx+8, cy+4, cz+1, core.CONTENT_AIR)
	-- Floor + ceiling
	fill(cx-8, cy-1, cz-2, cx+8, cy-1, cz+2, c_stonebrick)
	fill(cx-8, cy+5, cz-2, cx+8, cy+5, cz+2, c_stonebrick)
	-- Walls
	for x = cx-8, cx+8 do
		for y = cy, cy+4 do
			set(x, y, cz-2, c_stonebrick)
			set(x, y, cz+2, c_stonebrick)
		end
	end

	-- Portal room at one end: 7x5x7
	local rx = cx + 8
	fill(rx-3, cy, cz-3, rx+3, cy+6, cz+3, core.CONTENT_AIR)
	fill(rx-3, cy-1, cz-3, rx+3, cy-1, cz+3, c_stonebrick)
	fill(rx-3, cy+7, cz-3, rx+3, cy+7, cz+3, c_stonebrick)
	for y = cy, cy+6 do
		for z = cz-3, cz+3 do
			set(rx-4, y, z, c_stonebrick)
			set(rx+4, y, z, c_stonebrick)
		end
		for x = rx-3, rx+3 do
			set(x, y, cz-4, c_stonebrick)
			set(x, y, cz+4, c_stonebrick)
		end
	end

	-- End portal frame: 3x3 ring (corners empty, 8 frames with eyes)
	for dz = -1, 1 do
	for dx = -1, 1 do
		if not (dx == 0 and dz == 0) and not (math.abs(dx)==1 and math.abs(dz)==1) then
			-- Edge blocks (N, S, E, W and diagonals) = portal frames
			set(rx+dx, cy+1, cz+dz, c_end_portal_frame_eye)
		end
	end
	end
	-- Lava pool under the portal
	set(rx, cy, cz, c_lava)

	-- Silverfish spawner in the portal room
	set(rx, cy+1, cz+3, c_spawner)

	-- Bookshelves for decoration
	set(rx-3, cy+1, cz-3, c_bookshelf)
	set(rx+3, cy+1, cz-3, c_bookshelf)
end

-- Mineshaft: wooden support tunnels with rails.
-- Placed underground via register_on_generated.
local function place_mineshaft(vm, area, data, cx, cy, cz)
	local function set(x, y, z, cid)
		if area:containsp({x=x, y=y, z=z}) then
			data[area:index(x, y, z)] = cid
		end
	end
	-- Tunnel: 3 high, cleared through stone, with wood supports every 4 blocks
	for dx = -16, 16 do
		-- Clear tunnel
		for dy = 0, 2 do
			local cur = data[area:index(cx+dx, cy+dy, cz)]
			if cur == c_stone then
				set(cx+dx, cy+dy, cz, core.CONTENT_AIR)
			end
		end
		-- Floor supports
		set(cx+dx, cy-1, cz, c_oak_wood)
		-- Rails on the floor
		set(cx+dx, cy, cz, c_rail)

		-- Wood frame every 4 blocks
		if dx % 4 == 0 then
			set(cx+dx, cy, cz-1, c_oak_wood)
			set(cx+dx, cy, cz+1, c_oak_wood)
			set(cx+dx, cy+1, cz-1, c_oak_wood)
			set(cx+dx, cy+1, cz+1, c_oak_wood)
			set(cx+dx, cy+2, cz-1, c_oak_wood)
			set(cx+dx, cy+2, cz+1, c_oak_wood)
			set(cx+dx, cy+3, cz, c_oak_wood) -- top beam
		end
	end
end

-- Ocean monument: prismarine structure with sea lanterns.
-- ============================================================================
-- OCEAN MONUMENT — multi-room prismarine temple with two wings + penthouse
-- Minecraft monuments are 58x58x23 with a central body, two wings (elder
-- guardian rooms), a treasure room (gold), and a penthouse on top. We build
-- a simplified 21x21 footprint: central body + 2 wings + treasure room.
-- ============================================================================
local function place_ocean_monument(vm, area, data, cx, cy, cz)
	local set = make_set(area, data)
	local fill = make_fill(area, data)
	local AIR = core.CONTENT_AIR
	local P = c_prismarine
	local PD = c_prismarine_dark
	local SL = c_sea_lantern
	local hw = 10  -- half-width (21x21 footprint)
	local height = 10

	-- Helper: hollow box (walls only). Floor/ceiling added separately.
	local function hollow_box(x1, y1, z1, x2, y2, z2, cid)
		for y = y1, y2 do
		for z = z1, z2 do
		for x = x1, x2 do
			if x==x1 or x==x2 or y==y1 or y==y2 or z==z1 or z==z2 then
				set(x, y, z, cid)
			end
		end
		end
		end
	end

	-- === Central body ===
	-- floor
	fill(cx-hw, cy, cz-hw, cx+hw, cy, cz+hw, P)
	-- hollow shell
	hollow_box(cx-hw, cy, cz-hw, cx+hw, cy+height, cz+hw, P)
	-- clear interior water/air
	fill(cx-hw+1, cy+1, cz-hw+1, cx+hw-1, cy+height-1, cz+hw-1, AIR)

	-- === Internal room dividers (4 rooms inside) ===
	-- Cross-shaped internal walls at center
	for y = cy+1, cy+height-1 do
		for i = -hw+3, hw-3 do
			set(cx+i, y, cz, PD)
			set(cx, y, cz+i, PD)
		end
	end
	-- doorways in the cross walls
	for dy = 1, 3 do
		-- openings along X wall
		for dx in ipairs({-4, 4}) do set(cx+ (dx==1 and -4 or 4), cy+dy, cz, AIR) end
		for dz in ipairs({-4, 4}) do set(cx, cy+dy, cz+ (dz==1 and -4 or 4), AIR) end
	end

	-- === Two wings (elder guardian rooms) ===
	-- Left wing: small prismarine room extending -X
	local wing_h = 6
	fill(cx-hw-6, cy, cz-4, cx-hw-1, cy, cz+4, P)
	hollow_box(cx-hw-6, cy, cz-4, cx-hw-1, cy+wing_h, cz+4, P)
	fill(cx-hw-5, cy+1, cz-3, cx-hw-2, cy+wing_h-1, cz+3, AIR)
	-- elder guardian spawner in left wing
	set(cx-hw-3, cy+1, cz, c_spawner)
	-- Right wing: extending +X
	fill(cx+hw+1, cy, cz-4, cx+hw+6, cy, cz+4, P)
	hollow_box(cx+hw+1, cy, cz-4, cx+hw+6, cy+wing_h, cz+4, P)
	fill(cx+hw+2, cy+1, cz-3, cx+hw+5, cy+wing_h-1, cz+3, AIR)
	set(cx+hw+3, cy+1, cz, c_spawner)

	-- === Treasure room (gold blocks hidden in dark prismarine) ===
	-- A small chamber at the back with gold blocks
	local tx = cx
	local tz = cz + hw - 3
	fill(tx-2, cy+1, tz-2, tx+2, cy+1, tz+2, PD)
	set(tx-1, cy+1, tz-1, c_goldblock)
	set(tx+1, cy+1, tz-1, c_goldblock)
	set(tx-1, cy+1, tz+1, c_goldblock)
	set(tx+1, cy+1, tz+1, c_goldblock)

	-- === Penthouse (top center, main elder guardian) ===
	fill(cx-3, cy+height, cz-3, cx+3, cy+height+3, cz+3, P)
	fill(cx-2, cy+height+1, cz-2, cx+2, cy+height+2, cz+2, AIR)
	set(cx, cy+height+1, cz, c_spawner)  -- main elder guardian

	-- === Decor: sea lanterns at corners + dark prismarine pillars ===
	for _, off in ipairs({{-hw+2,-hw+2},{hw-2,-hw+2},{-hw+2,hw-2},{hw-2,hw-2}}) do
		set(cx+off[1], cy+1, cz+off[2], SL)
		set(cx+off[1], cy+height-1, cz+off[2], SL)
		for dy = 2, height-2 do
			set(cx+off[1], cy+dy, cz+off[2], PD)
		end
	end

	-- Main guardian spawner in the center floor
	set(cx, cy+1, cz, c_spawner)
end

-- ============================================================================
-- VILLAGE — houses + meeting point + farms + paths, scattered around center
-- Minecraft villages cluster 4-8 buildings around a meeting point (bell).
-- Each house has a different style (small hut, large house, butchery, etc).
-- Paths radiate from the center. A crop farm patches wheat/carrots.
-- Uses the blueprint system for all building definitions.
-- ============================================================================
local function place_village(vm, area, data, cx, cy, cz, seed, p2data)
	local set = make_set(area, data)
	local fill = make_fill(area, data)
	local pr = PseudoRandom((seed or 0) % 1000000)

	-- Building layout: .mts schematics from Mineclonia's own mcl_villages
	-- (WTFPL/CC content authored for this engine). Placed via the engine's
	-- native place_schematic_on_vmanip — no blueprint conversion, the
	-- engine handles param2 rotation natively.
	-- Offsets chosen so footprints don't overlap and writes stay within
	-- anchor +/-26 (the C++ anchor scan keeps anchors >= 28 from the
	-- emerged-area edge).
	local schem_dir = core.get_modpath("density_mapgen") .. "/schematics/villages/"
	local buildings = {
		{dx=-14, dz=-14, mts="house_1_bed.mts", w=9, d=8},
		{dx= 14, dz=-13, mts="house_2_bed.mts", w=11, d=8},
		{dx=-16, dz= 12, mts="house_4_bed.mts", w=11, d=13},
		{dx= 10, dz= 16, mts="butcher.mts", w=8, d=14},
		{dx= 17, dz= -1, mts="library.mts", w=14, d=14},
		{dx=  0, dz=-16, mts="weaponsmith.mts", w=11, d=9},
	}
	local well_mts = schem_dir .. "/well.mts"

	-- Level each building site Mineclonia-style ("turnip", after upstream
	-- mcl_util.create_ground_turnip + mcl_villages/foundation.lua). Two
	-- phases so neighbors can't carve each other:
	--   phase 1: round, terraced clearance above pad (wider near the
	--     ground, so cuts grade instead of standing as sheer strips);
	--   phase 2: round grass discs at pad level (+2, then +4 one lower),
	--     a tapering dirt root below (one step narrower per layer, filling
	--     only air), and a dirt-then-stone pack under the footprint.
	-- All clearance and mounding runs BEFORE any building placement (the
	-- farm's discs reach the butcher's west wall).
	local c_dirt = core.get_content_id("mcl_core:dirt")
	local c_stone = core.get_content_id("mcl_core:stone")
	local c_grass_block = core.get_content_id("mcl_core:dirt_with_grass")
	local c_podzol = core.get_content_id("mcl_core:podzol")
	local surface_cid = c_grass_block
	do
		local ok, bd = pcall(core.get_biome_data, { x = cx, y = cy, z = cz })
		if ok and bd then
			local bn = core.get_biome_name(bd.biome) or ""
			if bn:find("taiga") then surface_cid = c_podzol end
		end
	end
	local ok_sn, surface_name = pcall(core.get_name_from_content_id, surface_cid)
	-- Every village .mts borders ALL of its layers with mcl_villages:no_paths
	-- cells (plus one ground-level path_endpoint). Upstream registers those
	-- nodes and deletes every instance with an LBM, so their final state is
	-- plain air at every height — NOT a solid ring. Unregistered here, they
	-- blit as air anyway; map them to air explicitly. The pad surface sits
	-- one block below the schematic ground layer (see phase 2 below), so the
	-- ring cells at ground level are simply open air above the pad.
	local no_path_replacements
	if ok_sn then
		no_path_replacements = {
			["mcl_villages:no_paths"] = "air",
			-- path_endpoint sits right at the path junction in front of a
			-- door; solid here reads as one leftover block at the foot of
			-- the entrance steps. Air like the ring; the pad is below.
			["mcl_villages:path_endpoint"] = "air",
		}
	end

	local sites = {}
	for _, b in ipairs(buildings) do
		sites[#sites + 1] = { bx = cx + b.dx, bz = cz + b.dz, w = b.w, d = b.d }
	end
	sites[#sites + 1] = { bx = cx, bz = cz, w = 6, d = 6 }  -- well
	local fx, fz = cx, cz + 16
	local fw = 4
	sites[#sites + 1] = { bx = fx, bz = fz, w = fw * 2 + 1, d = fw * 2 + 1 }

	local function base_radius(w, d)
		return math.floor(math.max(w, d) / 2) + 1
	end
	-- circle over the footprint center covering it plus ext
	local function circle_site(bx, bz, w, d, ext, y, cid, only_air)
		local hw, hd = math.floor(w / 2), math.floor(d / 2)
		local base = base_radius(w, d)
		local r2 = (base + ext) * (base + ext)
		for x = bx - hw - ext, bx + hw + ext do
			for z = bz - hd - ext, bz + hd + ext do
				local dx, dz = x - bx, z - bz
				if dx * dx + dz * dz <= r2 and area:contains(x, y, z) then
					local vi = area:index(x, y, z)
					if not only_air or data[vi] == core.CONTENT_AIR then
						data[vi] = cid
					end
				end
			end
		end
	end

	-- Phase 1: terraced round clearance
	for _, s in ipairs(sites) do
		local bx, bz, w, d = s.bx, s.bz, s.w, s.d
		for y = cy + 1, math.min(cy + 11, area.MaxEdge.y) do
			local dy = y - cy
			local ext = (dy <= 2) and 4 or ((dy <= 4) and 3
				or ((dy <= 6) and 2 or 1))
			circle_site(bx, bz, w, d, ext, y, core.CONTENT_AIR, false)
		end
	end
	-- Phase 2: grass discs, tapering root, under-pack. The pad surface
	-- sits ONE BLOCK BELOW the schematic ground layer (cy): the buildings'
	-- foundation edges are lined with stair blocks (the entrance steps),
	-- which only read as steps if the ground is a step down — the
	-- foundation forms a 1-block plinth and the stairs are the rise.
	for _, s in ipairs(sites) do
		local bx, bz, w, d = s.bx, s.bz, s.w, s.d
		circle_site(bx, bz, w, d, 2, cy - 1, surface_cid, false)
		circle_site(bx, bz, w, d, 4, cy - 2, surface_cid, false)
		for layer = 0, 4 do
			circle_site(bx, bz, w, d, 3 - layer, cy - 3 - layer, c_dirt, true)
		end
		local hw, hd = math.floor(w / 2), math.floor(d / 2)
		for x = bx - hw, bx + hw do
			for z = bz - hd, bz + hd do
				local y = cy - 8
				local depth = 0
				while y > area.MinEdge.y + 1 and area:contains(x, y, z)
						and data[area:index(x, y, z)] == core.CONTENT_AIR do
					data[area:index(x, y, z)] = depth < 3 and c_dirt or c_stone
					depth = depth + 1
					y = y - 1
				end
			end
		end
	end

	-- Phase 2.5: grade the whole village core down to the pad plane.
	-- Natural columns whose surface pokes above the pad read as random
	-- strips and ridges between buildings, and make stair approaches
	-- uneven (pad on one side of a building, bump on the other). Cut
	-- every column whose top sits at cy or above down to cy-1; buildings
	-- rebuild their foundations when they place after this.
	local grade_half = 28
	for gx = cx - grade_half, cx + grade_half do
		for gz = cz - grade_half, cz + grade_half do
			local top = nil
			for y = cy + 10, cy, -1 do
				if area:contains(gx, y, gz)
						and data[area:index(gx, y, gz)] ~= core.CONTENT_AIR then
					top = y
					break
				end
			end
			if top then
				for y = cy, top do
					if area:contains(gx, y, gz) then
						data[area:index(gx, y, gz)] = core.CONTENT_AIR
					end
				end
				if area:contains(gx, cy - 1, gz)
						and data[area:index(gx, cy - 1, gz)] == core.CONTENT_AIR then
					data[area:index(gx, cy - 1, gz)] = surface_cid
				end
			end
		end
	end

	for _, b in ipairs(buildings) do
		local rot = ({0, 90, 180, 270})[pr:next(1, 4)]
		local pos = { x = cx + b.dx, y = cy, z = cz + b.dz }
		local mts_path = schem_dir .. "/" .. b.mts
		core.place_schematic_on_vmanip(vm, pos, mts_path,
			tostring(rot), no_path_replacements, true,
			{place_center_x = true, place_center_z = true})
		record_schem_box(pos, mts_path, rot, true)
	end

	-- Meeting point: well/fountain
	local well_pos = {x = cx, y = cy, z = cz}
	core.place_schematic_on_vmanip(vm, well_pos,
		schem_dir .. "/well.mts", "0", no_path_replacements, true,
		{place_center_x = true, place_center_z = true})
	record_schem_box(well_pos, schem_dir .. "/well.mts", 0, true)


	-- Farm (south of the fountain, clear of all footprints); site was
	-- terraformed with the buildings above. Sits on the pad surface, one
	-- below the schematic ground layer like everything else. Interior is
	-- all farmland with water channels (MC-style) — path-colored border
	-- rows between plots read as "dirt between the wheat".
	for x = fx-fw, fx+fw do
		for z = fz-fw, fz+fw do
			set(x, cy-1, z, c_farmland)
		end
	end
	for row = -fw+1, fw-1, 2 do
		for col = -fw+1, fw-1 do
			set(fx+col, cy-1, fz+row+1, c_water)
			set(fx+col, cy, fz+row, c_wheat ~= core.CONTENT_IGNORE and c_wheat or c_grass)
		end
	end
	for i = -fw, fw do
		set(fx+i, cy, fz-fw, c_oak_fence)
		set(fx+i, cy, fz+fw, c_oak_fence)
		set(fx-fw, cy, fz+i, c_oak_fence)
		set(fx+fw, cy, fz+i, c_oak_fence)
	end

	-- Job-site blocks (MC parity): professions whose workstation has no
	-- dedicated building live outdoors near the farm (composter=farmer,
	-- barrel=fisherman, cauldron=leatherworker). Butcher/library/weaponsmith
	-- workstations are already inside their blueprints; their outdoor
	-- duplicates were removed in the Phase 3 fold-in.
	-- Each block snaps down to the local ground: terrain slopes under the
	-- fixed cy, and a floating workstation is unreachable by villager
	-- pathfinding (they abort the claim).
	local jobsites = { c_composter, c_barrel, c_cauldron }
	for i, cid in ipairs(jobsites) do
		if cid ~= core.CONTENT_IGNORE then
			local jx = fx - fw + (i - 1) * 2
			local jz = fz + fw + 2
			local jy = cy + 1
			while jy > area.MinEdge.y + 1
					and data[area:index(jx, jy - 1, jz)] == core.CONTENT_AIR do
				jy = jy - 1
			end
			set(jx, jy, jz, cid)
		end
	end

	-- Paths: L-shaped from each building to center (grass/dirt only)
	local function safe_name(cid)
		if cid == core.CONTENT_IGNORE then return nil end
		local ok, name = pcall(core.get_name_from_content_id, cid)
		return ok and name or nil
	end
	for _, b in ipairs(buildings) do
		local px, pz = cx + b.dx, cz + b.dz
		while px ~= cx or pz ~= cz do
			-- paths run on the pad surface, one below the schematic ground
			local cid = data[area:index(px, cy - 1, pz)]
			local n = safe_name(cid)
			if n and (n:match("grass") or n:match("dirt") or n:match("podzol")
					or n:match("coarse")) then
				set(px, cy - 1, pz, c_grass_path)
			end
			if math.abs(px - cx) > math.abs(pz - cz) then
				px = px + (cx > px and 1 or -1)
			elseif pz ~= cz then
				pz = pz + (cz > pz and 1 or -1)
			else
				px = px + (cx > px and 1 or -1)
			end
		end
	end

	-- Lamp posts at path intersections, standing on the pad surface; pack
	-- any air under the post so a lamp on a downhill slope doesn't float
	for _, lp in ipairs({{-8,-4},{8,4},{-4,8},{4,-8}}) do
		local lp_pos = {x = cx + lp[1], y = cy - 1, z = cz + lp[2]}
		local lx, lz = lp_pos.x, lp_pos.z
		local y = cy - 2
		local depth = 0
		while y > area.MinEdge.y + 1 and area:contains(lx, y, lz)
				and data[area:index(lx, y, lz)] == core.CONTENT_AIR do
			set(lx, y, lz, depth < 3 and c_dirt or c_stone)
			depth = depth + 1
			y = y - 1
		end
		core.place_schematic_on_vmanip(vm, lp_pos,
			schem_dir .. "/lamp_1.mts", "0", no_path_replacements, true,
			{place_center_x = true, place_center_z = true})
		record_schem_box(lp_pos, schem_dir .. "/lamp_1.mts", 0, true)
	end
end

-- ============================================================================
-- ANCIENT CITY — sprawling underground ruin with central portal + structures
-- Minecraft ancient cities are large open caverns with a central ruined
-- portal (reinforced deepslate frame), surrounded by ruined structures
-- (small huts, towers), sculk-covered floor, and candles/loot.
-- ============================================================================
local function place_ancient_city(vm, area, data, cx, cy, cz, seed)
	local set = make_set(area, data)
	local fill = make_fill(area, data)
	local pr = PseudoRandom((seed or 0) % 1000000)
	local AIR = core.CONTENT_AIR
	local DS = c_deepslate
	local DSR = c_deepslate_reinf
	local SK = c_sculk
	local hw = 14  -- half-width (29x29 plaza)

	-- === Excavate the great hall (carve out of deepslate) ===
	fill(cx-hw, cy, cz-hw, cx+hw, cy+10, cz+hw, AIR)
	-- floor: sculk with basalt patches
	for z = cz-hw, cz+hw do
	for x = cx-hw, cx+hw do
		set(x, cy, z, pr:next(1, 5) == 1 and c_basalt or SK)
	end
	end
	-- outer walls + ceiling: deepslate
	for y = cy+1, cy+10 do
		for i = -hw, hw do
			set(cx-hw-1, y, cz+i, DS)
			set(cx+hw+1, y, cz+i, DS)
			set(cx+i, y, cz-hw-1, DS)
			set(cx+i, y, cz+hw+1, DS)
		end
	end
	fill(cx-hw-1, cy+11, cz-hw-1, cx+hw+1, cy+11, cz+hw+1, DS)

	-- === Central portal structure: large reinforced-deepslate arch ===
	-- A 7-wide, 6-tall frame with a dark center (the "ward" centerpiece)
	local px, py, pz = cx, cy+1, cz
	-- frame base + pillars + lintel (reinforced deepslate)
	fill(px-3, py, pz-1, px+3, py, pz+1, DSR)
	for dy = 1, 6 do
		set(px-3, py+dy, pz, DSR)
		set(px+3, py+dy, pz, DSR)
	end
	fill(px-3, py+7, pz-1, px+3, py+7, pz+1, DSR)
	-- dark center (crying obsidian — the portal's energy)
	set(px, py+2, pz, c_crying_obsidian)
	set(px, py+3, pz, c_crying_obsidian)
	-- soul sand around the base (spooky)
	for dz = -2, 2 do
	for dx = -4, 4 do
		set(px+dx, cy, pz+dz, c_soulsand)
	end
	end

	-- === Ruined structures around the plaza (4 small ruins at corners) ===
	for _, off in ipairs({{-hw+3,-hw+3},{hw-3,-hw+3},{-hw+3,hw-3},{hw-3,hw-3}}) do
		local rx, rz = cx + off[1], cz + off[2]
		-- small 3x3 ruined hut: partial walls + roof remnant
		fill(rx-1, cy+1, rz-1, rx+1, cy+1, rz+1, DS)
		fill(rx-1, cy+2, rz-1, rx+1, cy+4, rz+1, AIR)
		-- 2 surviving wall pillars (the others crumbled)
		for dy = 2, 4 do
			set(rx-1, cy+dy, rz-1, DS)
			set(rx+1, cy+dy, rz+1, DS)
		end
		-- partial roof
		set(rx-1, cy+5, rz, DS)
		set(rx, cy+5, rz, DS)
		-- loot chest inside
		set(rx, cy+1, rz, c_chest)
		-- sculk sensor at the entrance
		set(rx, cy+1, rz+2, c_sculk_catalyst)
	end

	-- === Pillars lining the plaza (streetlights of the city) ===
	for i = -hw+2, hw-2, 5 do
		-- along the X walls
		set(cx+i, cy+1, cz-hw+1, DS)
		set(cx+i, cy+2, cz-hw+1, DS)
		set(cx+i, cy+3, cz-hw+1, c_lantern)
		set(cx+i, cy+1, cz+hw-1, DS)
		set(cx+i, cy+2, cz+hw-1, DS)
		set(cx+i, cy+3, cz+hw-1, c_lantern)
	end
end

-- ============================================================================
-- END CITY — connected tower complex with bridges and optional ship
-- Minecraft end cities grow from a base tower. Each face may extend a bridge
-- to a smaller tower. One city has at most ONE ship, reachable via a bridge.
-- We build: base tower (3 floors) → bridge → mid tower → bridge → top tower
-- → optional ship off the top tower.
-- ============================================================================
local function place_end_city(vm, area, data, cx, cy, cz, seed)
	local pr = PseudoRandom((seed or 0) % 1000000)

	-- Phase 3: the city is composed from declarative pieces (endcity/base,
	-- tower9, tower7, bridge7, ship). Tower doorways face the connecting
	-- bridge via rotation (south at rot 0; rot 90 maps south -> west).
	blueprints.place(vm, area, data, cx, cy, cz, "endcity/base")
	blueprints.place(vm, area, data, cx, cy, cz, "endcity/tower9")

	-- Mid tower to the +X via a bridge at floor-2 height (cy+5).
	local bridge_y = cy + 5
	local mid_x = cx + 10
	blueprints.place(vm, area, data, cx + 6, bridge_y, cz, "endcity/bridge7", 0)
	blueprints.place(vm, area, data, mid_x, bridge_y, cz, "endcity/tower7", 90)

	-- Top tower to the +Z from the mid tower's roof.
	local mid_top = bridge_y + 7
	local top_z = cz + 10
	blueprints.place(vm, area, data, mid_x, mid_top + 1, cz + 6,
		"endcity/bridge7", 90)
	blueprints.place(vm, area, data, mid_x, mid_top + 1, top_z,
		"endcity/tower7", 90)

	-- End ship: 12.5% chance, branching off the mid tower.
	if pr:next(1, 8) == 1 then
		blueprints.place(vm, area, data, mid_x + 6, bridge_y + 6, cz,
			"endcity/bridge7", 0)
		blueprints.place(vm, area, data, mid_x + 12, bridge_y + 6, cz + 8,
			"endcity/ship", 0)
	end
end

-- Jungle temple: mossy cobble structure with dispenser traps and chests.
local function place_jungle_temple(vm, area, data, cx, cy, cz)
	local function set(x,y,z,cid) if area:containsp({x=x,y=y,z=z}) then data[area:index(x,y,z)]=cid end end
	local function fill(x1,y1,z1,x2,y2,z2,cid) for z=z1,z2 do for y=y1,y2 do for x=x1,x2 do set(x,y,z,cid) end end end end
	fill(cx-5,cy,cz-5,cx+5,cy,cz+5, c_mossycobble) -- floor
	fill(cx-5,cy+1,cz-5,cx+5,cy+4,cz+5, core.CONTENT_AIR) -- clear
	for y=1,4 do -- walls
		for dz=-5,5 do set(cx-5,cy+y,cz+dz,c_mossycobble); set(cx+5,cy+y,cz+dz,c_mossycobble) end
		for dx=-5,5 do set(cx+dx,cy+y,cz-5,c_mossycobble); set(cx+dx,cy+y,cz+5,c_mossycobble) end
	end
	fill(cx-6,cy+5,cz-6,cx+6,cy+5,cz+6,c_mossycobble) -- roof
	set(cx,cy+1,cz+5,core.CONTENT_AIR); set(cx,cy+2,cz+5,core.CONTENT_AIR) -- doorway
	set(cx-4,cy+1,cz-4,c_chest); set(cx+4,cy+1,cz+4,c_chest) -- chests
	set(cx,cy+4,cz,c_torch)
end

-- Swamp hut: small wooden hut on stilts over water.

-- ============================================================================
-- PILLAGER OUTPOST — tall dark oak watchtower + surrounding tent cluster
-- Minecraft outposts are a central tall tower with a few small tents/logs
-- scattered around, plus a target dummy. The tower is the landmark.
-- ============================================================================
local function place_pillager_outpost(vm, area, data, cx, cy, cz, seed)
	local set = make_set(area, data)
	local fill = make_fill(area, data)
	local pr = PseudoRandom((seed or 0) % 1000000)
	local AIR = core.CONTENT_AIR
	local W = c_dark_oak_wood
	local L = c_dark_oak_log

	-- === Central watchtower (5x5 footprint, 14 tall) ===
	fill(cx-3, cy, cz-3, cx+3, cy, cz+3, W)  -- base platform
	-- clear tower interior
	fill(cx-2, cy+1, cz-2, cx+2, cy+14, cz+2, AIR)
	-- tower walls
	for y = 1, 14 do
		for dz = -3, 3 do
			set(cx-3, cy+y, cz+dz, W)
			set(cx+3, cy+y, cz+dz, W)
		end
		for dx = -3, 3 do
			set(cx+dx, cy+y, cz-3, W)
			set(cx+dx, cy+y, cz+3, W)
		end
	end
	-- floor + roof
	fill(cx-3, cy+1, cz-3, cx+3, cy+1, cz+3, W)
	fill(cx-4, cy+15, cz-4, cx+4, cy+15, cz+4, W)
	-- windows on all 4 sides
	for _, side in ipairs({{"z",3},{"z",-3},{"x",3},{"x",-3}}) do
		for y = 5, 12, 3 do
			if side[1] == "z" then
				set(cx-1, cy+y, cz+side[2], c_glass)
				set(cx+1, cy+y, cz+side[2], c_glass)
			else
				set(cx+side[2], cy+y, cz-1, c_glass)
				set(cx+side[2], cy+y, cz+1, c_glass)
			end
		end
	end
	-- pillager spawner at the top
	set(cx, cy+13, cz, c_spawner)
	-- chest at the base
	set(cx-2, cy+2, cz-2, c_chest)

	-- === Surrounding tents (3-5 small lean-tos) ===
	local tent_count = pr:next(3, 5)
	for _ = 1, tent_count do
		local angle = pr:next(0, 628) / 100  -- 0 to ~2π
		local dist = 9 + pr:next(0, 4)
		local tx = cx + math.floor(dist * math.cos(angle))
		local tz = cz + math.floor(dist * math.sin(angle))
		-- small 3x3 tent: dark oak floor + log corners + wool/spruce roof
		fill(tx-1, cy, tz-1, tx+1, cy, tz+1, W)
		fill(tx-1, cy+1, tz-1, tx+1, cy+2, tz+1, AIR)
		for dy = 1, 2 do
			set(tx-1, cy+dy, tz-1, L)
			set(tx+1, cy+dy, tz-1, L)
			set(tx-1, cy+dy, tz+1, L)
			set(tx+1, cy+dy, tz+1, L)
		end
		-- tent "cloth" roof (spruce log surrogate)
		fill(tx-1, cy+3, tz-1, tx+1, cy+3, tz+1, c_spruce_log)
	end

	-- === Log pile + target dummy (outpost flavor) ===
	for dx = 0, 2 do
		set(cx + 7 + dx, cy, cz + 5, L)
		set(cx + 7 + dx, cy+1, cz + 5, L)
	end
end

-- Woodland mansion: large dark oak structure.
-- ============================================================================
-- WOODLAND MANSION — 3-floor dark oak complex with foyer + grand staircase
-- Minecraft mansions are huge (21x21 footprint), 3 floors, with a foyer,
-- grand staircase, and modular rooms off internal corridors. We build a
-- simplified version: outer walls + floors, foyer with staircase, and
-- procedurally-placed interior walls dividing each floor into rooms.
-- ============================================================================
local function place_woodland_mansion(vm, area, data, cx, cy, cz, seed)
	local set = make_set(area, data)
	local fill = make_fill(area, data)
	local pr = PseudoRandom((seed or 0) % 1000000)
	local AIR = core.CONTENT_AIR
	local W = c_dark_oak_wood
	local L = c_dark_oak_log
	local hw, hd = 12, 9  -- half-width, half-depth (25x19 footprint)
	local floors = 3
	local fh = 5  -- floor height

	-- Build the shell: floor, side walls, and clear interior for each of
	-- the 3 floors. The top floor is half-size (rear half only).
	for f = 0, floors - 1 do
		local fy = cy + f * fh
		local top = (f == floors - 1)
		-- this floor's depth: top floor is rear half only
		local d_back = hd
		local d_front = top and 0 or -hd
		-- floor (dark oak planks)
		fill(cx-hw, fy, cz+d_front, cx+hw, fy, cz+d_back, W)
		-- clear interior
		fill(cx-hw+1, fy+1, cz+d_front+1, cx+hw-1, fy+fh-1, cz+d_back-1, AIR)
		-- left/right side walls
		for y = fy+1, fy+fh do
			for dz = d_front, d_back do
				set(cx-hw, y, cz+dz, W)
				set(cx+hw, y, cz+dz, W)
			end
		end
	end

	-- Front/back walls (rebuilt per-floor so top floor gets its own front wall)
	for f = 0, floors - 1 do
		local fy = cy + f * fh
		local top = (f == floors - 1)
		local d_front = top and 0 or -hd
		local d_back = hd
		for y = fy+1, fy+fh do
			for dx = -hw, hw do
				set(cx+dx, y, cz+d_front, W)
				set(cx+dx, y, cz+d_back, W)
			end
		end
	end

	-- Roof: dark oak slabs over the whole footprint + overhang
	fill(cx-hw-1, cy + floors*fh, cz-hd-1, cx+hw+1, cy + floors*fh, cz+hd+1, W)

	-- === Foyer + grand staircase (ground floor, front-center) ===
	-- Entry door
	set(cx, cy+1, cz-hd, AIR)
	set(cx, cy+2, cz-hd, AIR)
	-- Grand staircase: 5 steps up from foyer to floor 2, centered
	for step = 0, 4 do
		fill(cx-2, cy+step, cz-hd+2+step, cx+2, cy+step, cz-hd+2+step, W)
		fill(cx-2, cy+step+1, cz-hd+2+step, cx+2, cy+step+1, cz-hd+2+step, AIR)
	end

	-- === Interior room dividers (procedural) ===
	-- On each floor, place 2-3 internal wall segments to create rooms.
	for f = 0, floors - 1 do
		local fy = cy + f * fh
		local top = (f == floors - 1)
		local d_front = top and 1 or -hd + 2
		local d_back = hd - 1
		-- internal wall running along X at a random Z
		local wall_z = cz + (d_front + d_back) / 2
		wall_z = math.floor(wall_z + 0.5)
		for y = fy+1, fy+fh-1 do
			for dx = -hw+2, hw-2, 2 do
				set(cx+dx, y, wall_z, W)
			end
		end
		-- doorway in the internal wall
		set(cx, fy+1, wall_z, AIR)
		set(cx, fy+2, wall_z, AIR)
	end

	-- === Windows + decor ===
	-- Tall windows on the front facade (ground floor)
	for _, dx in ipairs({-8, -4, 4, 8}) do
		set(cx+dx, cy+2, cz-hd, c_glass)
		set(cx+dx, cy+3, cz-hd, c_glass)
	end
	-- Corner pillars (dark oak logs) full height
	for _, off in ipairs({{-hw,-hd},{hw,-hd},{-hw,hd},{hw,hd}}) do
		for dy = 1, floors*fh - 1 do
			set(cx+off[1], cy+dy, cz+off[2], L)
		end
	end

	-- === Loot + spawners ===
	-- Evoker spawner in the top-floor rear room (the "boss" room)
	local top_fy = cy + (floors-1) * fh
	set(cx, top_fy+1, cz+hd-2, c_spawner)
	-- Chests in corners of each floor
	for f = 0, floors - 1 do
		local fy = cy + f * fh
		set(cx-hw+1, fy+1, cz+hd-1, c_chest)
		set(cx+hw-1, fy+1, cz+hd-1, c_chest)
	end
	-- Bookshelves along a wall (library room detail)
	for dx = -6, -3 do
		set(cx+dx, cy+1, cz+hd-1, c_bookshelf)
		set(cx+dx, cy+2, cz+hd-1, c_bookshelf)
	end
end

-- Ocean ruins: small cluster of mossy stone/sandstone blocks underwater.
local function place_ocean_ruins(vm, area, data, cx, cy, cz)
	local function set(x,y,z,cid) if area:containsp({x=x,y=y,z=z}) then data[area:index(x,y,z)]=cid end end
	-- Random scatter of blocks
	for _ = 1, 20 do
		local dx = math.random(-4, 4)
		local dz = math.random(-4, 4)
		local block = math.random(1,3)
		if block == 1 then set(cx+dx,cy,cz+dz,c_mossycobble)
		elseif block == 2 then set(cx+dx,cy,cz+dz,c_sandstone)
		else set(cx+dx,cy,cz+dz,c_stonebrick_mossy) end
		-- occasional partial wall
		if math.random() < 0.3 then
			set(cx+dx,cy+1,cz+dz, math.random() < 0.5 and c_mossycobble or c_sandstone)
		end
	end
	-- hidden chest
	if math.random() < 0.5 then
		set(cx+math.random(-2,2),cy+1,cz+math.random(-2,2),c_chest)
	end
end

-- Buried treasure: a chest buried just under the sand.

-- Nether fossil: scattered bone blocks on soul sand.

-- Bastion remnant: blackstone structure with gold/loot.
-- ============================================================================
-- BASTION REMNANT — 4-variant procedural blackstone complex
-- Minecraft has 4 bastion variants: bridge, hoglin stables, housing units,
-- treasure room. We pick one deterministically from the seed. All use
-- blackstone/polished blackstone brick construction with rampart walls.
-- ============================================================================
local function place_bastion_remnant(vm, area, data, cx, cy, cz, seed)
	local set = make_set(area, data)
	local fill = make_fill(area, data)
	local pr = PseudoRandom((seed or 0) % 1000000)
	local AIR = core.CONTENT_AIR
	local BS = c_blackstone
	local PB = c_polished_blackstone
	local BB = c_blackstone_bricks
	local variant = pr:next(1, 4)

	-- Shared helper: hollow blackstone box with floor.
	local function rampart(x1, z1, x2, z2, h, wall_cid)
		wall_cid = wall_cid or BB
		fill(x1, cy, z1, x2, cy, z2, PB)        -- floor
		fill(x1, cy+1, z1, x2, cy+h, z2, AIR)   -- clear interior
		for y = cy+1, cy+h do
			for z = z1, z2 do
				set(x1, y, z, wall_cid); set(x2, y, z, wall_cid)
			end
			for x = x1, x2 do
				set(x, y, z1, wall_cid); set(x, y, z2, wall_cid)
			end
		end
		fill(x1-1, cy+h+1, z1-1, x2+1, cy+h+1, z2+1, wall_cid)  -- roof overhang
	end

	if variant == 1 then
		-- === Bridge variant: large rampart + elevated bridge on pillars ===
		rampart(cx-7, cz-7, cx+7, cz+7, 7, BB)
		-- bridge extending +X on basalt pillars
		for i = 8, 18 do
			fill(cx+i, cy, cz-2, cx+i, cy, cz+2, BS)
			fill(cx+i, cy+1, cz-2, cx+i, cy+3, cz+2, AIR)
			-- support pillars every 3 blocks
			if i % 3 == 0 then
				for dy = -4, 0 do set(cx+i, cy+dy, cz-2, c_basalt); set(cx+i, cy+dy, cz+2, c_basalt) end
			end
		end
		-- piglin brute spawner in the main hall
		set(cx, cy+1, cz, c_spawner)
		-- gold + chests
		set(cx-5, cy+1, cz-5, c_chest)
		set(cx+5, cy+1, cz+5, c_chest)
		set(cx, cy+1, cz-5, c_goldblock)

	elseif variant == 2 then
		-- === Hoglin stables: three-part rampart with enclosures ===
		rampart(cx-8, cz-6, cx+8, cz+6, 6, BB)
		-- internal dividing walls (2 stables)
		for _, xoff in ipairs({-3, 3}) do
			for y = cy+1, cy+5 do
				for dz = -5, 5 do
					set(cx+xoff, y, cz+dz, BS)
				end
			end
			-- wide doorway for animals
			for dy = 1, 3 do set(cx+xoff, cy+dy, cz, AIR) end
		end
		-- hay/straw in stables (magma as surrogate for hoglin feed)
		for _, sx in ipairs({-5, 0, 5}) do
			set(cx+sx, cy+1, cz-3, c_magma)
			set(cx+sx, cy+1, cz+3, c_magma)
		end
		set(cx, cy+1, cz, c_spawner)
		set(cx-7, cy+1, cz-5, c_chest)

	elseif variant == 3 then
		-- === Housing units: multi-level ruined houses around courtyard ===
		rampart(cx-8, cz-8, cx+8, cz+8, 8, BB)
		-- upper floor (half the interior)
		fill(cx-7, cy+4, cz-7, cx+7, cy+4, cz, PB)
		fill(cx-7, cy+5, cz-7, cx+7, cy+7, cz, AIR)
		-- staircase access
		for step = 0, 3 do
			set(cx-5+step, cy+1+step, cz+3, PB)
		end
		-- central courtyard nether wart patch
		fill(cx-2, cy+1, cz+2, cx+2, cy+1, cz+5, c_soulsand)
		for dz = 2, 5 do for dx = -2, 2 do set(cx+dx, cy+2, cz+dz, c_nether_wart) end end
		-- loot
		set(cx+5, cy+1, cz-5, c_chest)
		set(cx-5, cy+5, cz-5, c_chest)
		set(cx, cy+1, cz, c_spawner)

	else
		-- === Treasure room: tall vertical, gold blocks at the bottom ===
		rampart(cx-6, cz-6, cx+6, cz+6, 12, BB)
		-- lava basin at the bottom (carve out floor, replace with lava)
		fill(cx-4, cy, cz-4, cx+4, cy, cz+4, c_nether_lava)
		-- suspended walkways with gold blocks
		for level = 1, 4 do
			local ly = cy + level * 2
			-- walkway ring
			for i = -5, 5 do
				set(cx+i, ly, cz-5, PB)
				set(cx+i, ly, cz+5, PB)
				set(cx-5, ly, cz+i, PB)
				set(cx+5, ly, cz+i, PB)
			end
			-- gold pile at center of each level
			set(cx, ly+1, cz, c_goldblock)
		end
		-- magma cube spawner + crying obsidian accents
		set(cx, cy+1, cz, c_spawner)
		set(cx-5, cy+1, cz-5, c_crying_obsidian)
		set(cx+5, cy+1, cz+5, c_crying_obsidian)
		set(cx, cy+13, cz, c_chest)
	end

	-- Shared: basalt pillars at the four outer corners
	for _, off in ipairs({{-8,-8},{-8,8},{8,-8},{8,8}}) do
		for dy = 1, 6 do set(cx+off[1], cy+dy, cz+off[2], c_basalt) end
	end
	-- glowstone lighting
	set(cx, cy+7, cz, c_glowstone)
end

-- Fossil: buried rib cage of bone blocks underground.
local function place_fossil(vm, area, data, cx, cy, cz)
	local function set(x,y,z,cid) if area:containsp({x=x,y=y,z=z}) then data[area:index(x,y,z)]=cid end end
	-- spine
	for dx=-4,4 do set(cx+dx,cy,cz,c_bone_block) end
	-- rib cage
	set(cx-4,cy+1,cz-1,c_bone_block); set(cx-4,cy+1,cz+1,c_bone_block)
	set(cx-2,cy+2,cz-2,c_bone_block); set(cx-2,cy+2,cz+2,c_bone_block)
	set(cx+2,cy+2,cz-2,c_bone_block); set(cx+2,cy+2,cz+2,c_bone_block)
	set(cx+4,cy+1,cz-1,c_bone_block); set(cx+4,cy+1,cz+1,c_bone_block)
	-- skull
	set(cx+5,cy+1,cz-1,c_bone_block); set(cx+5,cy+1,cz,c_bone_block); set(cx+5,cy+1,cz+1,c_bone_block)
	set(cx+6,cy+1,cz,c_coalblock) -- eye socket
end

-- End spikes: a ring of 10 obsidian pillars of varying heights, plus
-- a central end fountain bed. Generates as ONE structure from one hit.
-- This is the main island centerpiece, not individual scattered pillars.
local function place_end_spike(vm, area, data, cx, cy, cz)
	local function set(x,y,z,cid) if area:containsp({x=x,y=y,z=z}) then data[area:index(x,y,z)]=cid end end
	-- 10 pillars in a ring around the anchor, varying heights (like vanilla).
	-- Heights are surface-relative so they don't depend on absolute Y.
	local ring_radius = 20
	local heights = { 10, 12, 13, 14, 16, 18, 19, 20, 22, 24 }  -- above surface
	for i = 1, 10 do
		local angle = (i - 1) * (2 * math.pi / 10)
		local px = cx + math.floor(ring_radius * math.cos(angle) + 0.5)
		local pz = cz + math.floor(ring_radius * math.sin(angle) + 0.5)
		local pillar_r = 2
		local h = heights[i]
		-- Pillar stands on the surface at its own (px, pz), not the anchor's cy.
		-- Find this pillar's base surface (scan down from anchor cy for end stone).
		local base_y = cy
		for y = cy + 8, cy - 8, -1 do
			if area:contains(px, y, pz) then
				local c = data[area:index(px, y, pz)]
				if c == c_end_stone then base_y = y; break end
			end
		end
		if area:contains(px, base_y, pz) and
				data[area:index(px, base_y, pz)] == c_end_stone then
			for dy = 0, h do
				for dz = -pillar_r, pillar_r do
				for dx = -pillar_r, pillar_r do
					if dx*dx + dz*dz <= pillar_r*pillar_r then
						set(px+dx, base_y+dy, pz+dz, c_obsidian)
					end
				end
				end
			end
			-- iron bars cage on top (vanilla detail)
			set(px, base_y+h+1, pz, c_obsidian)
		end
	end
	-- Central end fountain: small obsidian+bedrock basin
	for dz=-2,2 do for dx=-2,2 do set(cx+dx,cy,cz+dz,c_obsidian) end end
	set(cx,cy+1,cz,core.CONTENT_AIR)
end

-- End gateway: small bedrock portal structure.
local function place_end_gateway(vm, area, data, cx, cy, cz)
	local function set(x,y,z,cid) if area:containsp({x=x,y=y,z=z}) then data[area:index(x,y,z)]=cid end end
	-- bedrock frame
	for _,off in ipairs({{0,0},{0,1},{0,-1},{1,0},{-1,0}}) do
		set(cx+off[1],cy,cz+off[2],c_obsidian)
		set(cx+off[1],cy+2,cz+off[2],c_obsidian)
	end
	set(cx,cy+1,cz,core.CONTENT_AIR) -- gateway center
end

-- Trail ruins: partially buried gravel + stone brick remnants.
local function place_trail_ruins(vm, area, data, cx, cy, cz)
	local function set(x,y,z,cid) if area:containsp({x=x,y=y,z=z}) then data[area:index(x,y,z)]=cid end end
	for _ = 1, 15 do
		local dx = math.random(-5,5)
		local dz = math.random(-5,5)
		local block = math.random(1,4)
		if block == 1 then set(cx+dx,cy,cz+dz,c_gravel)
		elseif block == 2 then set(cx+dx,cy,cz+dz,c_stonebrick_mossy)
		elseif block == 3 then set(cx+dx,cy,cz+dz,c_dirt)
		else set(cx+dx,cy,cz+dz,c_mossycobble) end
		if math.random() < 0.2 then set(cx+dx,cy+1,cz+dz,c_gravel) end
	end
	if math.random() < 0.6 then set(cx,cy+1,cz,c_chest) end
end

-- Trial chambers: underground copper-grate rooms with trial spawners.
local function place_trial_chambers(vm, area, data, cx, cy, cz)
	local function set(x,y,z,cid) if area:containsp({x=x,y=y,z=z}) then data[area:index(x,y,z)]=cid end end
	local function fill(x1,y1,z1,x2,y2,z2,cid) for z=z1,z2 do for y=y1,y2 do for x=x1,x2 do set(x,y,z,cid) end end end end
	fill(cx-6,cy,cz-6,cx+6,cy,cz+6,c_copper_grate) -- floor
	fill(cx-6,cy+1,cz-6,cx+6,cy+5,cz+6,core.CONTENT_AIR)
	-- tuff walls
	for y=1,5 do
		for dz=-6,6 do set(cx-7,cy+y,cz+dz,c_deepslate); set(cx+7,cy+y,cz+dz,c_deepslate) end
		for dx=-6,6 do set(cx+dx,cy+y,cz-7,c_deepslate); set(cx+dx,cy+y,cz+7,c_deepslate) end
	end
	fill(cx-7,cy+6,cz-7,cx+7,cy+6,cz+7,c_deepslate) -- ceiling
	-- trial spawners
	set(cx-3,cy+1,cz-3,c_trial_spawner); set(cx+3,cy+1,cz+3,c_trial_spawner)
	-- reward chest
	set(cx,cy+1,cz,c_chest)
end
----------------------------------------------------------------------
-- Placement logging: [MGDENSITY-GATE] records each ACCEPTED structure
-- placement, so a zone hit without a matching GATE line was rejected by its
-- dispatch gate (biome/surface mismatch) -- visible to the tour tooling.
-- Durable village anchors: the per-chunk-once guard (placed_per_chunk)
-- resets every callback, and the same chunk area can emit hits more than
-- once (partial re-emerges, neighbor-margin rescans) — without this
-- registry those rescans placed overlapping second villages 4 blocks
-- from the first. Single emerge thread => plain global table is safe.
local village_anchors = rawget(_G, "village_anchors") or {}
rawset(_G, "village_anchors", village_anchors)
local VILLAGE_MIN_DIST = 100

-- Shared anchor registry for all overworld surface structures (villages,
-- ruined portals, desert temples/wells, igloos, shipwrecks). Whichever
-- structure places second in a session checks this table and skips, so
-- structures never generate on top of each other. Nether/end zones don't
-- participate: their coordinates are independent of overworld x/z.
local structure_anchors = rawget(_G, "structure_anchors") or {}
rawset(_G, "structure_anchors", structure_anchors)

local function record_structure_anchor(zone, x, z)
	structure_anchors[zone .. "|" .. x .. "|" .. z] = true
	if zone == "village" then
		village_anchors[x .. "|" .. z] = true
	end
end

-- True if a recorded structure anchor sits within min_dist of (x, z).
-- ignore_zone: don't count that zone's own anchors (e.g. a ruined portal
-- keeps checking villages but not other portals). want_zone: count ONLY
-- that zone (the village-only checks used by trees/spikes/boulders).
local function anchor_too_close(x, z, min_dist, ignore_zone, want_zone)
	local md = min_dist or VILLAGE_MIN_DIST
	md = md * md
	for key, _ in pairs(structure_anchors) do
		local zone, ax, az = key:match("^(%a+)|(%-?%d+)|(%-?%d+)$")
		if zone and zone ~= ignore_zone and (not want_zone or zone == want_zone) then
			local dx, dz = x - tonumber(ax), z - tonumber(az)
			if dx * dx + dz * dz < md then
				return true
			end
		end
	end
	return false
end

local function village_too_close(x, z, min_dist)
	return anchor_too_close(x, z, min_dist, nil, "village")
end

local function log_place(zone, x, y, z)
	core.log("action", ("[MGDENSITY-GATE] placed %s at (%d,%d,%d)"):format(
		tostring(zone), x, y, z))
end

core.register_on_feature_placement(function(vm, hits)
	-- Diagnostic: log each zone hit (emerge-thread Lua state is separate from
	-- the server env, so tally via server.log grep [MGDENSITY-ZONE]).
	for _, hit in ipairs(hits) do
		minetest.log("action", ("[MGDENSITY-ZONE] zone=%s at (%d,%d,%d)"):format(
			tostring(hit.zone), hit.x, hit.y, hit.z))
	end

	local minp, maxp = vm:get_emerged_area()
	local area = VoxelArea:new({MinEdge = minp, MaxEdge = maxp})
	local data = vm:get_data()
	local param2_data = vm:get_param2_data()
	local modified = false
	local p2_modified = false
	local placed_per_chunk = {}
	pending_schem_boxes = {}

	-- Minimum tree spacing is now enforced in the C++ engine via
	-- min_spacing=5 on the zone definition (deterministic grid check,
	-- cross-chunk-safe). The per-callback distance tracking is no longer
	-- needed — it couldn't see across chunk boundaries and allowed
	-- overlapping trees at chunk edges.

	for _, hit in ipairs(hits) do
		-- Per-chunk zones: the C++ sends multiple candidate anchors; place
		-- at most ONE per zone per chunk (the first whose gate passes).
		if hit.zone ~= "trees" and placed_per_chunk[hit.zone] then
			goto next_hit
		end

		if hit.zone == "trees" then
			-- No trees in or near village sites: canopy swallows the
			-- buildings and trunks punch through walls.
			if village_too_close(hit.x, hit.z, 40) then
				goto next_hit
			end
			local pos = { x = hit.x, y = hit.y, z = hit.z }
			local bdata = core.get_biome_data(pos)
			if not bdata then goto next_hit end
			local biome_name = core.get_biome_name(bdata.biome)
			if not biome_name then goto next_hit end
			local bt = biome_trees[biome_name]
			if not bt or #bt.trees == 0 then goto next_hit end

			-- Per-biome density filter: the C++ zone fires at a fixed rate
			-- (~4% per column); scale that by the biome's density multiplier
			-- so forests stay dense and plains stay sparse.
			local pr = PseudoRandom(hit.seed % 1000000)
			if pr:next(1, 1000) > bt.density * 1000 then
				goto next_hit
			end

			local tree_type = bt.trees[pr:next(1, #bt.trees)]
			local schem_path = pick_schematic(tree_type, hit.seed)
			if not schem_path then goto next_hit end

			-- Shift the placement Y down by the trunk's offset within the
			-- schematic. Tree schematics have air/leaves below the trunk;
			-- without this correction the trunk would float above ground.
			local trunk_offset = get_schematic_offset_y(schem_path)
			local place_pos = { x = hit.x, y = hit.y - trunk_offset, z = hit.z }

			-- Lua picks the rotation (not "random") so the placement box
			-- recorded below is exact.
			local tree_rot = ({0, 90, 180, 270})[pr:next(1, 4)]
			core.place_schematic_on_vmanip(vm, place_pos, schem_path, tree_rot,
				nil, false,
				{ place_center_x = true, place_center_y = false,
				  place_center_z = true })
			record_schem_box(place_pos, schem_path, tree_rot, true)

		elseif hit.zone == "desert_well" then
			local pos = { x = hit.x, y = hit.y, z = hit.z }
			local bdata = core.get_biome_data(pos)
			if not bdata then goto next_hit end
			local biome_name = core.get_biome_name(bdata.biome)
			if biome_name ~= "desert" and biome_name ~= "beach" then
				goto next_hit
			end
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_sand then goto next_hit end
			if anchor_too_close(hit.x, hit.z, nil, "desert_well") then goto next_hit end

			blueprints.place(vm, area, data, hit.x, hit.y, hit.z, "desert_well")
			record_structure_anchor("desert_well", hit.x, hit.z)
			placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true

		elseif hit.zone == "nether_fortress" then
			-- Any solid nether surface (MC fortresses span all nether
			-- biomes); the old netherrack-only gate silently dropped the
			-- fortress in soul-sand/crimson regions.
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			local surf = data[surf_idx]
			if surf == c_netherrack or surf == c_soulsand
					or surf == c_soul_soil or surf == c_crimson_nylium then
				place_nether_fortress(vm, area, data, hit.x, hit.y, hit.z, hit.seed)
				placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true
			end

		elseif hit.zone == "desert_temple" then
			local pos = { x = hit.x, y = hit.y, z = hit.z }
			local bdata = core.get_biome_data(pos)
			if not bdata then goto next_hit end
			local biome_name = core.get_biome_name(bdata.biome)
			if biome_name ~= "desert" then goto next_hit end
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_sand then goto next_hit end
			if anchor_too_close(hit.x, hit.z, nil, "desert_temple") then goto next_hit end

			blueprints.place(vm, area, data, hit.x, hit.y, hit.z, "desert_temple")
			record_structure_anchor("desert_temple", hit.x, hit.z)
			placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true

		elseif hit.zone == "ruined_portal" then
			-- Ruined portals appear in any overworld biome on solid ground.
			-- Accept any non-air, non-water surface; stay clear of other
			-- structures (a portal inside a village reads as wreckage).
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			local surf_cid = data[surf_idx]
			if surf_cid == core.CONTENT_AIR or surf_cid == c_water
					or surf_cid == core.CONTENT_IGNORE then
				goto next_hit
			end
			if anchor_too_close(hit.x, hit.z, nil, "ruined_portal") then goto next_hit end

			blueprints.place(vm, area, data, hit.x, hit.y, hit.z, "ruined_portal")
			record_structure_anchor("ruined_portal", hit.x, hit.z)
			placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true

		elseif hit.zone == "igloo" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_snowblock then goto next_hit end
			if anchor_too_close(hit.x, hit.z, nil, "igloo") then goto next_hit end
			blueprints.place(vm, area, data, hit.x, hit.y, hit.z, "igloo")
			record_structure_anchor("igloo", hit.x, hit.z)
			placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true

		elseif hit.zone == "shipwreck" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			local surf_cid = data[surf_idx]
			if surf_cid ~= c_sand and surf_cid ~= c_gravel
					and surf_cid ~= c_water then goto next_hit end
			if anchor_too_close(hit.x, hit.z, nil, "shipwreck") then goto next_hit end
			place_shipwreck(vm, area, data, hit.x, hit.y, hit.z, hit.seed)
			record_structure_anchor("shipwreck", hit.x, hit.z)
			placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true

		elseif hit.zone == "ice_spike" or hit.zone == "boulder" then
			-- Feature-zone decorations: keep them out of village sites
			-- (a spike field in a village read as jumbled wreckage).
			if village_too_close(hit.x, hit.z) then
				goto next_hit
			end
			local hpr = PseudoRandom((hit.seed or 0) % 1000000 + 1)
			local variant = (hpr:next(1, 4) <= 3) and "small" or "large"
			local rot = ({0, 90, 180, 270})[hpr:next(1, 4)]
			blueprints.place(vm, area, data, hit.x, hit.y, hit.z,
				hit.zone .. "/" .. variant, rot, param2_data)

		elseif hit.zone == "village" then
			-- Villages generate on grass, podzol, or coarse dirt (savanna).
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			local surf_cid = data[surf_idx]
			if surf_cid ~= c_grass and surf_cid ~= c_podzol
					and surf_cid ~= c_coarse_dirt then
				goto next_hit
			end
			if anchor_too_close(hit.x, hit.z) then
				goto next_hit -- any structure (village or otherwise) within 100
			end
			place_village(vm, area, data, hit.x, hit.y, hit.z, hit.seed, param2_data)
			p2_modified = true
			record_structure_anchor("village", hit.x, hit.z)
			placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true

		elseif hit.zone == "end_city" then
			-- End cities only place on end stone surface
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_end_stone then goto next_hit end
			place_end_city(vm, area, data, hit.x, hit.y, hit.z, hit.seed)
			placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true

		elseif hit.zone == "end_spike" then
			-- End spikes are a one-shot global feature: 10 fixed obsidian
			-- pillars around (0,0) on the main end island. Only place from
			-- the chunk that contains the origin; the anchor column is just
			-- the trigger — the ring MUST center on world origin, otherwise
			-- an island-edge anchor drops the pillars off the island.
			local dist = math.sqrt(hit.x * hit.x + hit.z * hit.z)
			if dist > 48 then goto next_hit end  -- not the main-island chunk
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_end_stone then goto next_hit end
			place_end_spike(vm, area, data, 0, hit.y, 0)
			placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true

		elseif hit.zone == "end_gateway" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_end_stone then goto next_hit end
			place_end_gateway(vm, area, data, hit.x, hit.y, hit.z)
			placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true

		elseif hit.zone == "ocean_monument" then
			-- Ocean monuments place on sand underwater (ocean floor)
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			local surf_cid = data[surf_idx]
			if surf_cid == c_sand then
				place_ocean_monument(vm, area, data, hit.x, hit.y, hit.z)
				placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true
			end

		elseif hit.zone == "jungle_temple" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_grass then goto next_hit end
			place_jungle_temple(vm, area, data, hit.x, hit.y, hit.z)
			placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true

		elseif hit.zone == "swamp_hut" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_water or data[surf_idx] == c_grass then
				blueprints.place(vm, area, data, hit.x, hit.y, hit.z, "swamp_hut")
				placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true
			end

		elseif hit.zone == "pillager_outpost" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_grass or data[surf_idx] == c_podzol then
				place_pillager_outpost(vm, area, data, hit.x, hit.y, hit.z, hit.seed)
				placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true
			end

		elseif hit.zone == "woodland_mansion" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_grass then
				place_woodland_mansion(vm, area, data, hit.x, hit.y, hit.z, hit.seed)
				placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true
			end

		elseif hit.zone == "ocean_ruins" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_sand or data[surf_idx] == c_gravel then
				place_ocean_ruins(vm, area, data, hit.x, hit.y, hit.z)
				placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true
			end

		elseif hit.zone == "buried_treasure" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_sand or data[surf_idx] == c_gravel then
				blueprints.place(vm, area, data, hit.x, hit.y, hit.z, "buried_treasure")
				placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true
			end

		elseif hit.zone == "bastion_remnant" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			local surf = data[surf_idx]
			if surf == c_netherrack or surf == c_soulsand
					or surf == c_soul_soil or surf == c_crimson_nylium then
				place_bastion_remnant(vm, area, data, hit.x, hit.y, hit.z, hit.seed)
				placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true
			end

		elseif hit.zone == "nether_fossil" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			local surf = data[surf_idx]
			if surf == c_netherrack or surf == c_soulsand
					or surf == c_soul_soil or surf == c_crimson_nylium then
				blueprints.place(vm, area, data, hit.x, hit.y, hit.z, "nether_fossil")
				placed_per_chunk[hit.zone] = true log_place(hit.zone, hit.x, hit.y, hit.z) modified = true
			end
		end
		::next_hit::
	end

	-- Merge vm-direct schematic writes back into the table snapshots:
	-- inside each recorded box, copy cells where the vm differs from the
	-- snapshot (i.e. the schematic wrote there — any other cell is
	-- identical in both stores, so loose boxes are harmless).
	if #pending_schem_boxes > 0 then
		local vmdata = vm:get_data()
		local vmp2 = vm:get_param2_data()
		for _, box in ipairs(pending_schem_boxes) do
			for x = box[1], box[2] do
			for y = box[3], box[4] do
			for z = box[5], box[6] do
				if area:contains(x, y, z) then
					local vi = area:index(x, y, z)
					if vmdata[vi] ~= data[vi] then
						data[vi] = vmdata[vi]
						modified = true
					end
					if vmp2[vi] ~= param2_data[vi] then
						param2_data[vi] = vmp2[vi]
						p2_modified = true
					end
				end
			end
			end
			end
		end
	end

	if modified then
		vm:set_data(data)
	end
	if p2_modified then
		vm:set_param2_data(param2_data)
	end
end)

-- Dungeon loot: place chests at dungeon room centers (reported via gennotify).
-- The on_generated callback runs after the C++ dungeon carver. We only place
-- the chest NODE here — the server-side ABM in init.lua fills it with loot
-- when the chunk loads (the mapgen env can't access get_meta/inventory).
local c_chest = core.get_content_id("mcl_chests:chest")
local cobble = core.get_content_id("mcl_core:cobble")

core.register_on_generated(function(genvm, minp, maxp, blockseed)
	local vm, emin, emax = core.get_mapgen_object("voxelmanip")
	local area = VoxelArea:new({ MinEdge = emin, MaxEdge = emax })
	local data = vm:get_data()
	local modified = false
	local pr = PseudoRandom(blockseed)

	-- Dungeon chests: place at dungeon room centers (from gennotify)
	local gennotify = core.get_mapgen_object("gennotify")
	local dungeons = gennotify and gennotify.dungeon
	if dungeons then
		for _, room_center in ipairs(dungeons) do
			local cx = room_center.x
			local cy = room_center.y - 1
			local cz = room_center.z
			if area:containsp({x=cx, y=cy, z=cz}) and data[area:index(cx, cy, cz)] == cobble then
				local above_idx = area:index(cx, cy + 1, cz)
				if area:containsp({x=cx, y=cy+1, z=cz}) and data[above_idx] == core.CONTENT_AIR then
					data[above_idx] = c_chest
					modified = true
				end
			end
		end
	end

	-- Stronghold: very rare, deep underground.
	-- MC: 128 total in concentric rings. ~1 per 100 mapgen chunks.
	if minp.y <= 0 and pr:next(1, 100) == 1 then
		local cx = math.floor((minp.x + maxp.x) / 2)
		local cz = math.floor((minp.z + maxp.z) / 2)
		local cy = nil
		for y = math.min(maxp.y, 0), minp.y, -1 do
			if area:contains(cx, y, cz) and data[area:index(cx, y, cz)] == c_stone then
				cy = y
				break
			end
		end
		if cy then
			core.log("action", ("[MGDENSITY-RARE] placed stronghold at (%d,%d,%d)"):format(cx, cy, cz))
			place_stronghold(vm, area, data, cx, cy, cz)
			modified = true
		end
	end

	-- Mineshaft: MC spacing=1 (very common). ~25% per underground chunk.
	if minp.y <= 0 and pr:next(1, 4) == 1 then
		local cx = math.floor((minp.x + maxp.x) / 2)
		local cz = math.floor((minp.z + maxp.z) / 2)
		local cy = nil
		for y = math.min(maxp.y, 0), minp.y, -1 do
			if area:contains(cx, y, cz) and data[area:index(cx, y, cz)] == c_stone then
				cy = y
				break
			end
		end
		if cy then
			core.log("action", ("[MGDENSITY-RARE] placed mineshaft at (%d,%d,%d)"):format(cx, cy, cz))
			place_mineshaft(vm, area, data, cx, cy, cz)
			modified = true
		end
	end

	-- Ancient city: MC spacing=24. ~1 per 115 mapgen chunks.
	if minp.y <= 0 and pr:next(1, 115) == 1 then
		local cx = math.floor((minp.x + maxp.x) / 2)
		local cz = math.floor((minp.z + maxp.z) / 2)
		local cy = nil
		for y = math.min(maxp.y, 0), minp.y, -1 do
			if area:contains(cx, y, cz) and data[area:index(cx, y, cz)] == c_stone then
				cy = y
				break
			end
		end
		if cy then
			core.log("action", ("[MGDENSITY-RARE] placed ancient_city at (%d,%d,%d)"):format(cx, cy, cz))
			place_ancient_city(vm, area, data, cx, cy, cz, blockseed)
			modified = true
		end
	end

	-- Fossil: MC spacing=2 (common in desert/swamp). ~50% per underground chunk.
	if minp.y <= 0 and pr:next(1, 2) == 1 then
		local cx = math.floor((minp.x + maxp.x) / 2)
		local cz = math.floor((minp.z + maxp.z) / 2)
		local cy = nil
		for y = math.min(maxp.y, 0), minp.y, -1 do
			if area:contains(cx, y, cz) and data[area:index(cx, y, cz)] == c_stone then
				cy = y
				break
			end
		end
		if cy then
			core.log("action", ("[MGDENSITY-RARE] placed fossil at (%d,%d,%d)"):format(cx, cy, cz))
			place_fossil(vm, area, data, cx, cy, cz)
			modified = true
		end
	end

	-- Trail ruins: MC spacing=34. ~1 per 230 surface chunks.
	if minp.y > 0 and pr:next(1, 230) == 1 then
		local cx = math.floor((minp.x + maxp.x) / 2)
		local cz = math.floor((minp.z + maxp.z) / 2)
		-- find surface
		for y = maxp.y, minp.y, -1 do
			if area:contains(cx, y, cz) and (data[area:index(cx, y, cz)] == c_grass
					or data[area:index(cx, y, cz)] == c_sand) then
				place_trail_ruins(vm, area, data, cx, y, cz)
				modified = true
				break
			end
		end
	end

	-- Trial chambers: MC spacing=34. ~1 per 230 underground chunks.
	if minp.y <= 0 and pr:next(1, 230) == 1 then
		local cx = math.floor((minp.x + maxp.x) / 2)
		local cz = math.floor((minp.z + maxp.z) / 2)
		local cy = nil
		for y = math.min(maxp.y, 0), minp.y, -1 do
			if area:contains(cx, y, cz) and data[area:index(cx, y, cz)] == c_stone then
				cy = y
				break
			end
		end
		if cy then
			core.log("action", ("[MGDENSITY-RARE] placed trial_chambers at (%d,%d,%d)"):format(cx, cy, cz))
			place_trial_chambers(vm, area, data, cx, cy, cz)
			modified = true
		end
	end

	if modified then
		vm:set_data(data)
	end
end)

core.log("action", "[density_mapgen] mapgen script loaded (full structure suite)")
