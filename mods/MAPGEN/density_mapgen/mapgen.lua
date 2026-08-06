-- mapgen.lua: runs in the MAPGEN environment (separate Lua state).
-- Feature-placement callback: called once per chunk after terrain +
-- biome surface layering. The engine C++ pass already decided WHERE
-- features fire (deterministic, position-seeded); this callback decides
-- WHAT to place based on the biome at each hit position.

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
local c_oak_fence = core.get_content_id("mcl_fences:oak_fence")
-- Village building materials
local c_oak_log = core.get_content_id("mcl_trees:tree_oak")
local c_stair_oak = core.get_content_id("mcl_stairs:stair_oak")
local c_glass_pane = core.get_content_id("mcl_panes:glass_natural")
local c_cobble_wall = core.get_content_id("mcl_walls:cobble_wall")
local c_furnace = core.get_content_id("mcl_furnaces:furnace")
local c_smoker = core.get_content_id("mcl_smoker:smoker")
local c_grindstone = core.get_content_id("mcl_grindstone:grindstone")
local c_lectern = core.get_content_id("mcl_lectern:lectern")
local c_bed_white = core.get_content_id("mcl_beds:bed_white_bottom")
local c_cauldron = core.get_content_id("mcl_cauldrons:cauldron")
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

local function place_desert_well(vm, area, data, cx, cy, cz)
	-- A 3x3 well, 4 blocks tall, with water in the center.
	for dz = -1, 1 do
	for dx = -1, 1 do
		local fi = area:index(cx + dx, cy, cz + dz)
		if data[fi] == c_sand or data[fi] == c_sandstone then
			data[fi] = c_sandstone
		end
	end
	end
	data[area:index(cx, cy + 1, cz)] = c_water
	for dy = 1, 4 do
		for _, off in ipairs({{-1,-1},{-1,1},{1,-1},{1,1}}) do
			local pi = area:index(cx + off[1], cy + dy, cz + off[2])
			if area:containsp({x=cx+off[1], y=cy+dy, z=cz+off[2]}) then
				data[pi] = c_sandstone
			end
		end
	end
	for dz = -1, 1 do
	for dx = -1, 1 do
		if not (dx == 0 and dz == 0) then
			local ti = area:index(cx + dx, cy + 4, cz + dz)
			if area:containsp({x=cx+dx, y=cy+4, z=cz+dz}) then
				data[ti] = c_sandstone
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
	local set = make_set(area, data)
	local fill = make_fill(area, data)
	local pr = PseudoRandom((seed or 0) % 1000000)

	-- Material palette
	local NB = c_nether_brick       -- nether brick block (walls, floor)
	local NBF = c_nether_brick_fence
	local AIR = core.CONTENT_AIR

	-- Build an enclosed corridor segment from (x1,y,z1) to (x2,y,z2) along
	-- the X or Z axis. 7-wide internal (3 blocks tall), walls=floor=ceiling=NB.
	-- dir: "x" or "z". length is the distance along that axis.
	local function corridor(ox, oz, dir, length, oy)
		oy = oy or cy
		local hw = 2  -- half-width: corridor is 5 wide (walls at ±2)
		if dir == "x" then
			local x1, x2 = math.min(ox, ox+length), math.max(ox, ox+length)
			-- carve + floor + ceiling
			fill(x1, oy+1, oz-hw+1, x2, oy+3, oz+hw-1, AIR)
			fill(x1, oy,   oz-hw,   x2, oy,   oz+hw,   NB)
			fill(x1, oy+4, oz-hw,   x2, oy+4, oz+hw,   NB)
			-- walls
			for x = x1, x2 do
				for y = oy+1, oy+3 do
					set(x, y, oz-hw, NB)
					set(x, y, oz+hw, NB)
				end
			end
		else
			local z1, z2 = math.min(oz, oz+length), math.max(oz, oz+length)
			fill(ox-hw+1, oy+1, z1, ox+hw-1, oy+3, z2, AIR)
			fill(ox-hw,   oy,   z1, ox+hw,   oy,   z2, NB)
			fill(ox-hw,   oy+4, z1, ox+hw,   oy+4, z2, NB)
			for z = z1, z2 do
				for y = oy+1, oy+3 do
					set(ox-hw, y, z, NB)
					set(ox+hw, y, z, NB)
				end
			end
		end
	end

	-- Blaze spawner platform: a fenced outdoor platform with the spawner.
	local function blaze_platform(ox, oz, oy)
		oy = oy or cy
		local r = 5
		-- floor
		fill(ox-r, oy, oz-r, ox+r, oy, oz+r, NB)
		-- clear above
		fill(ox-r, oy+1, oz-r, ox+r, oy+5, oz+r, AIR)
		-- corner pillars with nether-brick fences
		for _, off in ipairs({{-r,-r},{-r,r},{r,-r},{r,r}}) do
			for dy = 1, 5 do
				set(ox+off[1], oy+dy, oz+off[2], NBF)
			end
			-- solid corner post
			for dy = 0, 6 do
				set(ox+off[1], oy+dy, oz+off[2], dy < 1 and NB or (dy > 5 and NB or NBF))
			end
		end
		-- blaze spawner in center
		set(ox, oy+1, oz, c_spawner)
		-- glowstone lighting
		set(ox, oy+6, oz, c_glowstone)
	end

	-- Nether wart garden: soul sand patch with wart, enclosed by stairs.
	local function wart_garden(ox, oz, oy)
		oy = oy or cy
		local r = 3
		fill(ox-r, oy, oz-r, ox+r, oy, oz+r, c_soulsand)
		-- wart on top
		for dz = -r+1, r-1 do
		for dx = -r+1, r-1 do
			set(ox+dx, oy+1, oz+dz, c_nether_wart)
		end
		end
		-- surrounding nether brick floor
		fill(ox-r-1, oy, oz-r-1, ox+r+1, oy, oz+r+1, NB)
		fill(ox-r-1, oy, oz-r-1, ox+r+1, oy, oz-r-1, NB)
		fill(ox-r-1, oy, oz+r+1, ox+r+1, oy, oz+r+1, NB)
		fill(ox-r-1, oy, oz-r-1, ox-r-1, oy, oz+r+1, NB)
		fill(ox+r+1, oy, oz-r-1, ox+r+1, oy, oz+r+1, NB)
		-- re-apply soul sand (overdrawn by border)
		fill(ox-r, oy, oz-r, ox+r, oy, oz+r, c_soulsand)
		for dz = -r+1, r-1 do
		for dx = -r+1, r-1 do
			set(ox+dx, oy+1, oz+dz, c_nether_wart)
		end
		end
	end

	-- Lava well: a small 3x3 well of lava in the floor (the fortress hub
	-- landmark in Minecraft). Returns nothing; modifies in place.
	local function lava_well(ox, oz, oy)
		fill(ox-1, oy,   oz-1, ox+1, oy,   oz+1, NB)
		fill(ox-1, oy+1, oz-1, ox+1, oy+1, oz+1, c_nether_lava)
		set(ox, oy+1, oz, c_nether_lava)
	end

	-- === Central crossing (19x7 footprint at the anchor) ===
	-- Build the hub: a 7x7 room with 4 corridor stubs extending each cardinal
	-- direction for 4 blocks. This is the root everything connects to.
	local hub_r = 3
	-- floor + ceiling
	fill(cx-hub_r, cy, cz-hub_r, cx+hub_r, cy, cz+hub_r, NB)
	fill(cx-hub_r, cy+6, cz-hub_r, cx+hub_r, cy+6, cz+hub_r, NB)
	-- clear interior
	fill(cx-hub_r, cy+1, cz-hub_r, cx+hub_r, cy+5, cz+hub_r, AIR)
	-- walls
	for y = cy+1, cy+5 do
		for i = -hub_r, hub_r do
			set(cx-hub_r, y, cz+i, NB)
			set(cx+hub_r, y, cz+i, NB)
			set(cx+i, y, cz-hub_r, NB)
			set(cx+i, y, cz+hub_r, NB)
		end
	end
	-- doorways in each wall (3-wide, 2-tall)
	for _, dir in ipairs({"x","z"}) do
		for _, sgn in ipairs({-1, 1}) do
			for dy = 1, 2 do
				if dir == "x" then
					for dz = -1, 1 do
						set(cx + sgn*hub_r, cy+dy, cz+dz, AIR)
					end
				else
					for dx = -1, 1 do
						set(cx+dx, cy+dy, cz + sgn*hub_r, AIR)
					end
				end
			end
		end
	end
	-- lava well in center of hub
	lava_well(cx, cz, cy)
	-- glowstone in hub ceiling
	set(cx, cy+6, cz, c_glowstone)
	set(cx-2, cy+6, cz-2, c_glowstone)
	set(cx+2, cy+6, cz+2, c_glowstone)

	-- === Procedural arms growth ===
	-- From each cardinal door, grow a corridor that may hit one of:
	-- blaze platform, wart garden, dead-end, or another crossing stub.
	-- Each arm's length and endpoint type is decided by the PRNG.
	local arm_len = 12 + pr:next(0, 8)  -- 12-20 blocks
	for _, arm in ipairs({
		{dir="x", dx=1,  dz=0},
		{dir="x", dx=-1, dz=0},
		{dir="z", dx=0,  dz=1},
		{dir="z", dx=0,  dz=-1},
	}) do
		local start_off = hub_r + 1  -- first block past the doorway
		local sx = cx + arm.dx * start_off
		local sz = cz + arm.dz * start_off
		-- corridor from doorway outward
		if arm.dir == "x" then
			corridor(sx - (arm.dx < 0 and arm_len or 0), sz, "x", arm_len, cy)
		else
			corridor(sx, sz - (arm.dz < 0 and arm_len or 0), "z", arm_len, cy)
		end
		-- endpoint type (deterministic per arm via PRNG)
		local end_x = cx + arm.dx * (start_off + arm_len)
		local end_z = cz + arm.dz * (start_off + arm_len)
		local etype = pr:next(1, 4)
		if etype == 1 then
			blaze_platform(end_x, end_z, cy)
		elseif etype == 2 then
			wart_garden(end_x, end_z, cy)
		elseif etype == 3 then
			-- dead-end: cap with a wall + small loot alcove
			fill(end_x-2, cy+1, end_z-2, end_x+2, cy+1, end_z+2, AIR)
			set(end_x, cy+1, end_z, c_chest)
			set(end_x + arm.dx*2, cy+3, end_z + arm.dz*2, c_glowstone)
		else
			-- blaze platform variant (most common in MC)
			blaze_platform(end_x, end_z, cy)
		end
	end

	-- === Upper level: staircase + second-floor bridge ===
	-- A staircase from the hub up to an elevated open-air bridge.
	local stair_x = cx + 4
	for dy = 1, 6 do
		fill(stair_x, cy+dy, cz-1, stair_x, cy+dy, cz+1, NB)
		set(stair_x, cy+dy, cz, AIR)
	end
	-- Open-air bridge extending +X from the staircase top (no ceiling)
	local bridge_len = 14
	local bridge_y = cy + 6
	fill(stair_x+1, bridge_y, cz-1, stair_x+bridge_len, bridge_y, cz+1, NB)
	fill(stair_x+1, bridge_y+1, cz-1, stair_x+bridge_len, bridge_y+1, cz+1, AIR)
	-- fence rails on the bridge
	for x = stair_x+1, stair_x+bridge_len do
		set(x, bridge_y+1, cz-2, NBF)
		set(x, bridge_y+1, cz+2, NBF)
		set(x, bridge_y, cz-2, NB)
		set(x, bridge_y, cz+2, NB)
	end
	-- second blaze platform at the bridge end
	blaze_platform(stair_x+bridge_len, cz, bridge_y)
end

-- Desert temple: a pyramid of sandstone with a hidden chamber underneath
-- containing a loot chest and a TNT pressure-plate trap.
local function place_desert_temple(vm, area, data, cx, cy, cz)
	local function set(x, y, z, cid)
		if area:containsp({x=x, y=y, z=z}) then
			data[area:index(x, y, z)] = cid
		end
	end

	-- Pyramid base (11x11), tapering to a point at the top.
	-- Level 0 (base): radius 5, Level 1: radius 4, ... Level 5: radius 0
	for level = 0, 5 do
		local r = 5 - level
		local y = cy + level
		for dz = -r, r do
		for dx = -r, r do
			-- Hollow pyramid: only walls on the perimeter
			if math.abs(dx) == r or math.abs(dz) == r or level == 5 then
				set(cx + dx, y, cz + dz, c_sandstone)
			end
		end
		end
	end

	-- Interior: clear out and place floor
	for level = 0, 4 do
		local r = 5 - level
		for dz = -r+1, r-1 do
		for dx = -r+1, r-1 do
			set(cx + dx, cy + level, cz + dz, core.CONTENT_AIR)
		end
		end
	end
	-- Floor
	for dz = -4, 4 do
	for dx = -4, 4 do
		set(cx + dx, cy, cz + dz, c_sandstone)
	end
	end

	-- Underground chamber (below the temple floor)
	for dz = -2, 2 do
	for dx = -2, 2 do
		-- Carve out a 3-deep pit
		for dy = 1, 3 do
			set(cx + dx, cy - dy, cz + dz, core.CONTENT_AIR)
		end
	end
	end

	-- Loot chest at the bottom of the pit
	set(cx, cy - 3, cz, c_chest)

	-- TNT trap: 2x2 TNT under pressure plate (simulated with TNT blocks
	-- adjacent to the chest)
	set(cx - 1, cy - 3, cz - 1, c_tnt)
	set(cx + 1, cy - 3, cz + 1, c_tnt)

	-- Pillars at the 4 corners (decorative)
	for _, off in ipairs({{-5,-5},{-5,5},{5,-5},{5,5}}) do
		for dy = 0, 6 do
			set(cx + off[1], cy + dy, cz + off[2], c_sandstone)
		end
	end
end

-- Ruined portal: a broken obsidian frame with crying stone and a few
-- magma/glowstone blocks. Appears scattered in any biome.
local function place_ruined_portal(vm, area, data, cx, cy, cz)
	local function set(x, y, z, cid)
		if area:containsp({x=x, y=y, z=z}) then
			data[area:index(x, y, z)] = cid
		end
	end

	-- A 4x5 obsidian portal frame, partially broken (ruined)
	-- Layout (front view):
	--   O O O O
	--   O . . O
	--   O . . O
	--   O . . O
	--   O O O O
	-- We place it with some blocks missing for a "ruined" look.
	local pattern = {
		{1,1,1,1},
		{1,0,0,1},
		{1,0,0,1},
		{1,0,0,0},  -- missing corner
		{0,1,1,1},  -- broken bottom
	}

	for row = 1, 5 do
		for col = 1, 4 do
			if pattern[row][col] == 1 then
				-- Use the hit seed to randomly skip some blocks (ruined look)
				local should_place = true
				if (row + col) % 3 == 0 then should_place = false end
				if should_place then
					set(cx + col - 2, cy + 5 - row, cz, c_obsidian)
				end
			end
		end
	end

	-- Some stone/dirt around the base for grounding
	for dz = -1, 1 do
	for dx = -2, 2 do
		set(cx + dx, cy, cz + dz, c_stone)
	end
	end
end

-- Igloo: a small snow dome with a hidden basement entrance.
local function place_igloo(vm, area, data, cx, cy, cz)
	local function set(x, y, z, cid)
		if area:containsp({x=x, y=y, z=z}) then
			data[area:index(x, y, z)] = cid
		end
	end
	-- Snow dome (5x3x5)
	for dz = -2, 2 do
	for dx = -2, 2 do
		-- Floor
		set(cx+dx, cy, cz+dz, c_snowblock)
	end
	end
	-- Walls (hollow)
	for level = 1, 2 do
		local r = 2
		for dz = -r, r do
		for dx = -r, r do
			if math.abs(dx) == r or math.abs(dz) == r then
				set(cx+dx, cy+level, cz+dz, c_snowblock)
			end
		end
		end
	end
	-- Top
	for dz = -1, 1 do
	for dx = -1, 1 do
		set(cx+dx, cy+3, cz+dz, c_snowblock)
	end
	end
	-- Doorway (clear 2 blocks on one side)
	set(cx, cy+1, cz+2, core.CONTENT_AIR)
	set(cx, cy+2, cz+2, core.CONTENT_AIR)
end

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
-- ============================================================================
local function place_village(vm, area, data, cx, cy, cz, seed)
	local set = make_set(area, data)
	local fill = make_fill(area, data)
	local pr = PseudoRandom((seed or 0) % 1000000)
	local AIR = core.CONTENT_AIR
	local LOG = c_oak_log      -- oak log corner posts (universal in MC villages)
	local COB = c_cobble       -- cobblestone walls
	local PLANK = c_oak_planks -- oak plank floor/filler
	local STAIR = c_stair_oak  -- oak stairs for roofs
	local PANE = c_glass_pane  -- glass pane windows
	local GP = c_glass_pane ~= core.CONTENT_IGNORE and c_glass_pane or c_glass

	-- Helper: 2-high doorway
	local function door(wx, wy, wz)
		set(wx, wy,   wz, AIR)
		set(wx, wy+1, wz, AIR)
	end

	-- Helper: log corner posts at the 4 corners of a building
	local function corner_posts(x1, z1, x2, z2, y1, y2)
		for dy = y1, y2 do
			set(x1, cy+dy, z1, LOG)
			set(x2, cy+dy, z1, LOG)
			set(x1, cy+dy, z2, LOG)
			set(x2, cy+dy, z2, LOG)
		end
	end

	-- Helper: gable roof using stairs (sloped sides, flat top)
	-- Spans from (x1,z1) to (x2,z2), starting at roof_y.
	-- The gable runs along the X axis (peaks along X).
	local function gable_roof_x(x1, z1, x2, z2, roof_y)
		local half = math.floor((z2 - z1) / 2)
		for level = 0, half do
			local z_lo = z1 + level
			local z_hi = z2 - level
			for x = x1 - 1, x2 + 1 do
				if level < half then
					set(x, roof_y + level, z_lo, STAIR)
					set(x, roof_y + level, z_hi, STAIR)
				else
					-- Peak: solid planks
					set(x, roof_y + level, z_lo, PLANK)
				end
			end
		end
	end

	-- Helper: pyramid roof (stepped, narrowing to a point)
	local function pyramid_roof(x1, z1, x2, z2, roof_y)
		local half_x = math.floor((x2 - x1) / 2)
		local half_z = math.floor((z2 - z1) / 2)
		local levels = math.max(half_x, half_z)
		for level = 0, levels do
			local mx1 = x1 - 1 + level
			local mx2 = x2 + 1 - level
			local mz1 = z1 - 1 + level
			local mz2 = z2 + 1 - level
			if mx1 <= mx2 and mz1 <= mz2 then
				-- Ring of stairs at this level
				for x = mx1, mx2 do
					set(x, roof_y + level, mz1, STAIR)
					set(x, roof_y + level, mz2, STAIR)
				end
				for z = mz1+1, mz2-1 do
					set(mx1, roof_y + level, z, STAIR)
					set(mx2, roof_y + level, z, STAIR)
				end
				-- Fill interior with planks
				if mx1 < mx2 and mz1 < mz2 then
					fill(mx1+1, roof_y+level, mz1+1, mx2-1, roof_y+level, mz2-1, PLANK)
				end
			end
		end
	end

	-- === Building type 1: Small House (5×5, log corners + cobble, pyramid roof) ===
	local function small_house(hx, hz)
		local r = 2  -- half-width
		-- Floor
		fill(hx-r, cy, hz-r, hx+r, cy, hz+r, PLANK)
		-- Clear interior
		fill(hx-r, cy+1, hz-r, hx+r, cy+3, hz+r, AIR)
		-- Walls (cobble between log corners)
		for dy = 1, 3 do
			for dz = -r, r do
				set(hx-r, cy+dy, hz+dz, COB)
				set(hx+r, cy+dy, hz+dz, COB)
			end
			for dx = -r+1, r-1 do
				set(hx+dx, cy+dy, hz-r, COB)
				set(hx+dx, cy+dy, hz+r, COB)
			end
		end
		-- Log corners
		corner_posts(hx-r, hz-r, hx+r, hz+r, 1, 4)
		-- Door + windows
		door(hx, cy, hz+r)
		set(hx-r, cy+2, hz, GP)
		set(hx+r, cy+2, hz, GP)
		-- Pyramid roof
		pyramid_roof(hx-r, hz-r, hx+r, hz+r, cy+4)
		-- Interior: bed
		set(hx-1, cy+1, hz-1, c_bed_white ~= core.CONTENT_IGNORE and c_bed_white or PLANK)
		set(hx, cy+3, hz, c_torch)
	end

	-- === Building type 2: Medium House (7×5, planks, gable roof, 2 beds) ===
	local function medium_house(hx, hz)
		local hw, hd = 3, 2
		fill(hx-hw, cy, hz-hd, hx+hw, cy, hz+hd, PLANK)
		fill(hx-hw, cy+1, hz-hd, hx+hw, cy+4, hz+hd, AIR)
		-- Walls: cobble lower, planks upper
		for dy = 1, 4 do
			local wall = dy <= 2 and COB or PLANK
			for dz = -hd, hd do
				set(hx-hw, cy+dy, hz+dz, wall)
				set(hx+hw, cy+dy, hz+dz, wall)
			end
			for dx = -hw+1, hw-1 do
				set(hx+dx, cy+dy, hz-hd, wall)
				set(hx+dx, cy+dy, hz+hd, wall)
			end
		end
		corner_posts(hx-hw, hz-hd, hx+hw, hz+hd, 1, 5)
		-- Door + windows
		door(hx, cy, hz+hd)
		set(hx-hw, cy+2, hz, GP)
		set(hx+hw, cy+2, hz, GP)
		set(hx-hw, cy+3, hz-1, GP)
		-- Gable roof along X axis
		gable_roof_x(hx-hw, hz-hd, hx+hw, hz+hd, cy+5)
		-- Interior: 2 beds, table
		set(hx-2, cy+1, hz-1, c_bed_white ~= core.CONTENT_IGNORE and c_bed_white or PLANK)
		set(hx+2, cy+1, hz-1, c_bed_white ~= core.CONTENT_IGNORE and c_bed_white or PLANK)
		set(hx, cy+1, hz, c_oak_fence)  -- table leg
		set(hx, cy+2, hz, c_oak_planks) -- table top
		set(hx, cy+4, hz, c_torch)
		-- Chimney
		for dy = 1, 6 do set(hx+hw, cy+dy, hz-hd, COB) end
	end

	-- === Building type 3: Butcher Shop (6×4, smoker, fenced yard) ===
	local function butcher_shop(hx, hz)
		local hw, hd = 3, 2
		fill(hx-hw, cy, hz-hd, hx+hw, cy, hz+hd, PLANK)
		fill(hx-hw, cy+1, hz-hd, hx+hw, cy+3, hz+hd, AIR)
		for dy = 1, 3 do
			for dz = -hd, hd do set(hx-hw, cy+dy, hz+dz, COB); set(hx+hw, cy+dy, hz+dz, COB) end
			for dx = -hw+1, hw-1 do set(hx+dx, cy+dy, hz-hd, COB); set(hx+dx, cy+dy, hz+hd, COB) end
		end
		corner_posts(hx-hw, hz-hd, hx+hw, hz+hd, 1, 4)
		-- Gable roof
		gable_roof_x(hx-hw, hz-hd, hx+hw, hz+hd, cy+4)
		-- Chimney with cobble wall cap
		for dy = 1, 5 do set(hx, cy+dy, hz-hd, COB) end
		set(hx, cy+5, hz-hd, c_cobble_wall ~= core.CONTENT_IGNORE and c_cobble_wall or COB)
		-- Door + window
		door(hx, cy, hz+hd)
		set(hx-hw, cy+2, hz, GP)
		-- Interior: smoker + counter
		set(hx-1, cy+1, hz-1, c_smoker ~= core.CONTENT_IGNORE and c_smoker or c_furnace)
		set(hx+1, cy+1, hz, c_smooth_stone ~= core.CONTENT_IGNORE and c_smooth_stone or COB)
		-- Fenced yard in front with hay bales
		for dz = hd+1, hd+3 do
			for dx = -hw, hw do
				set(hx+dx, cy, hz+dz, c_grass_path)
			end
		end
		for dz = hd+1, hd+3 do
			set(hx-hw, cy+1, hz+dz, c_oak_fence)
			set(hx+hw, cy+1, hz+dz, c_oak_fence)
		end
		set(hx-hw+1, cy+1, hz+hd+2, c_hay)
		set(hx+hw-1, cy+1, hz+hd+2, c_hay)
	end

	-- === Building type 4: Library (7×5, 2 floors, bookshelves, lectern) ===
	local function library(hx, hz)
		local hw, hd = 3, 2
		fill(hx-hw, cy, hz-hd, hx+hw, cy, hz+hd, PLANK)
		fill(hx-hw, cy+1, hz-hd, hx+hw, cy+6, hz+hd, AIR)
		-- 2-floor walls: cobble ground, planks upper
		for dy = 1, 6 do
			local wall = dy <= 3 and COB or PLANK
			for dz = -hd, hd do set(hx-hw, cy+dy, hz+dz, wall); set(hx+hw, cy+dy, hz+dz, wall) end
			for dx = -hw+1, hw-1 do set(hx+dx, cy+dy, hz-hd, wall); set(hx+dx, cy+dy, hz+hd, wall) end
		end
		corner_posts(hx-hw, hz-hd, hx+hw, hz+hd, 1, 7)
		-- Second floor
		fill(hx-hw+1, cy+4, hz-hd+1, hx+hw-1, cy+4, hz+hd-1, PLANK)
		-- Gable roof
		gable_roof_x(hx-hw, hz-hd, hx+hw, hz+hd, cy+7)
		-- Door + windows (both floors)
		door(hx, cy, hz+hd)
		set(hx-hw, cy+2, hz, GP)
		set(hx+hw, cy+5, hz, GP)
		-- Interior: bookshelves along walls, lecterns on ground floor
		for dz = -hd+1, hd-1 do
			set(hx-hw+1, cy+1, hz+dz, c_bookshelf)
			set(hx-hw+1, cy+2, hz+dz, c_bookshelf)
		end
		set(hx, cy+1, hz-1, c_lectern ~= core.CONTENT_IGNORE and c_lectern or c_bookshelf)
		-- Upper floor: more bookshelves + chest
		set(hx+hw-1, cy+5, hz, c_bookshelf)
		set(hx+hw-1, cy+6, hz, c_bookshelf)
		set(hx, cy+5, hz, c_chest)
		-- Balcony railing on upper floor
		for dx = -hw+1, hw-1 do set(hx+dx, cy+5, hz+hd, c_oak_fence) end
	end

	-- === Building type 5: Weaponsmith (5×3, forge, furnaces, grindstone) ===
	local function weaponsmith(hx, hz)
		local hw, hd = 2, 1
		fill(hx-hw, cy, hz-hd, hx+hw, cy, hz+hd, COB)
		fill(hx-hw, cy+1, hz-hd, hx+hw, cy+3, hz+hd, AIR)
		for dy = 1, 3 do
			for dz = -hd, hd do set(hx-hw, cy+dy, hz+dz, COB); set(hx+hw, cy+dy, hz+dz, COB) end
			for dx = -hw+1, hw-1 do set(hx+dx, cy+dy, hz-hd, COB); set(hx+dx, cy+dy, hz+hd, COB) end
		end
		corner_posts(hx-hw, hz-hd, hx+hw, hz+hd, 1, 4)
		-- Gable roof along X
		gable_roof_x(hx-hw, hz-hd, hx+hw, hz+hd, cy+4)
		-- Chimney
		for dy = 1, 5 do set(hx+hw, cy+dy, hz, COB) end
		set(hx+hw, cy+5, hz, c_cobble_wall ~= core.CONTENT_IGNORE and c_cobble_wall or COB)
		-- Door + window
		door(hx, cy, hz+hd)
		set(hx-hw, cy+2, hz, GP)
		-- Interior: 2 furnaces, grindstone, chest
		set(hx-1, cy+1, hz-hd, c_furnace ~= core.CONTENT_IGNORE and c_furnace or COB)
		set(hx+1, cy+1, hz-hd, c_furnace ~= core.CONTENT_IGNORE and c_furnace or COB)
		set(hx, cy+1, hz, c_grindstone ~= core.CONTENT_IGNORE and c_grindstone or COB)
		set(hx-1, cy+1, hz+1, c_chest)
		-- Lava forge (small, contained by cobble)
		set(hx, cy+1, hz-hd+1, c_lava)
	end

	-- === Place buildings with generous spacing ===
	local buildings = {
		{dx=-16, dz=-12, fn=small_house},
		{dx=-14, dz= 10, fn=medium_house},
		{dx=  2, dz=-16, fn=butcher_shop},
		{dx= 16, dz=-10, fn=weaponsmith},
		{dx= 14, dz= 12, fn=medium_house},
		{dx= -2, dz= 16, fn=library},
		{dx= -16, dz=  0, fn=small_house},
	}
	for _, b in ipairs(buildings) do
		b.fn(cx + b.dx, cz + b.dz)
	end

	-- === Meeting point ===
	fill(cx-2, cy, cz-2, cx+2, cy, cz+2, c_grass_path)
	set(cx, cy+1, cz, c_cobble)
	set(cx, cy+2, cz, c_cobble)
	set(cx, cy+3, cz, c_bell ~= core.CONTENT_IGNORE and c_bell or c_lantern)

	-- === Well ===
	local wx, wz = cx + 8, cz - 4
	fill(wx-1, cy, wz-1, wx+1, cy, wz+1, COB)
	set(wx, cy+1, wz, c_water)
	for dy = 1, 4 do
		for _, off in ipairs({{-1,-1},{-1,1},{1,-1},{1,1}}) do
			set(wx+off[1], cy+dy, wz+off[2], COB)
		end
	end
	for dz = -1, 1 do
	for dx = -1, 1 do
		if not (dx==0 and dz==0) then set(wx+dx, cy+4, wz+dz, COB) end
	end
	end

	-- === Farm (offset corner, away from buildings) ===
	local fx, fz = cx - 14, cz + 16
	local fw = 4
	fill(fx-fw, cy, fz-fw, fx+fw, cy, fz+fw, c_grass_path)
	for row = -fw+1, fw-1, 2 do
		for col = -fw+1, fw-1 do
			set(fx+col, cy, fz+row, c_farmland)
			set(fx+col, cy+1, fz+row, c_wheat ~= core.CONTENT_IGNORE and c_wheat or c_grass)
		end
		for col = -fw+1, fw-1 do
			set(fx+col, cy, fz+row+1, c_water)
		end
	end
	for i = -fw, fw do
		set(fx+i, cy+1, fz-fw, c_oak_fence)
		set(fx+i, cy+1, fz+fw, c_oak_fence)
		set(fx-fw, cy+1, fz+i, c_oak_fence)
		set(fx+fw, cy+1, fz+i, c_oak_fence)
	end

	-- === Paths (only on grass/dirt, L-shaped to center) ===
	local function safe_name(cid)
		if cid == core.CONTENT_IGNORE then return nil end
		local ok, name = pcall(core.get_name_from_content_id, cid)
		return ok and name or nil
	end
	for _, b in ipairs(buildings) do
		local px, pz = cx + b.dx, cz + b.dz
		while px ~= cx or pz ~= cz do
			local cid = data[area:index(px, cy, pz)]
			local n = safe_name(cid)
			if n and (n:match("grass") or n:match("dirt") or n:match("podzol")
					or n:match("coarse")) then
				set(px, cy, pz, c_grass_path)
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

	-- === Lamp posts ===
	for _, lp in ipairs({{-8,-4},{8,4},{-4,8},{4,-8}}) do
		for dy = 1, 3 do set(cx+lp[1], cy+dy, cz+lp[2], c_oak_fence) end
		set(cx+lp[1], cy+4, cz+lp[2], c_lantern)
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
	local set = make_set(area, data)
	local fill = make_fill(area, data)
	local pr = PseudoRandom((seed or 0) % 1000000)
	local AIR = core.CONTENT_AIR

	-- Build a purpur tower of given half-width and height at (ox, base_y, oz).
	-- Returns the Y of the roof (top of the tower). Adds end rods on corners.
	local function tower(ox, oy, oz, hw, height)
		-- floor
		fill(ox-hw, oy, oz-hw, ox+hw, oy, oz+hw, c_purpur)
		-- walls + interior clear
		for y = oy+1, oy+height-1 do
			for i = -hw, hw do
				set(ox-hw, y, oz+i, c_purpur)
				set(ox+hw, y, oz+i, c_purpur)
				set(ox+i, y, oz-hw, c_purpur)
				set(ox+i, y, oz+hw, c_purpur)
			end
		end
		fill(ox-hw+1, oy+1, oz-hw+1, ox+hw-1, oy+height-1, oz+hw-1, AIR)
		-- roof
		fill(ox-hw, oy+height, oz-hw, ox+hw, oy+height, oz+hw, c_purpur)
		-- purpur pillar corners
		for _, off in ipairs({{-hw+1,-hw+1},{-hw+1,hw-1},{hw-1,-hw+1},{hw-1,hw-1}}) do
			for dy = 1, height-1 do
				set(ox+off[1], oy+dy, oz+off[2], c_purpur_pillar)
			end
		end
		-- end rods on roof corners
		for _, off in ipairs({{-hw,-hw},{-hw,hw},{hw,-hw},{hw,hw}}) do
			set(ox+off[1], oy+height+1, oz+off[2], c_end_rod)
		end
		return oy + height
	end

	-- A horizontal bridge of given length at base_y, along dir "x"/"z".
	-- Purpur slab floor, open sides, 2 blocks tall.
	local function bridge(ox, oy, oz, dir, len)
		for i = 0, len-1 do
			local bx, bz = ox, oz
			if dir == "x" then bx = ox + i
			else bz = oz + i end
			-- floor (3 wide)
			for w = -1, 1 do
				if dir == "x" then set(bx, oy, bz+w, c_purpur)
				else set(bx+w, oy, bz, c_purpur) end
			end
			-- end rods every 4 blocks (vanilla detail)
			if i % 4 == 3 then
				if dir == "x" then set(bx, oy+2, bz, c_end_rod)
				else set(bx, oy+2, bz, c_end_rod) end
			end
		end
	end

	-- The end ship: a small floating boat with a dragon head, an elytra frame
	-- in the stern, and a brewing stand. Built at (ox, oy, oz) facing -dir.
	local function end_ship(ox, oy, oz)
		-- hull: 7x4x7 box
		for dy = 0, 4 do
			for dz = -3, 3 do
			for dx = -3, 3 do
				local edge = (math.abs(dx) == 3 or math.abs(dz) == 3 or dy == 4)
				if edge then
					set(ox+dx, oy+dy, oz+dz, c_purpur)
				else
					set(ox+dx, oy+dy, oz+dz, AIR)
				end
			end
			end
		end
		-- floor
		fill(ox-3, oy, oz-3, ox+3, oy, oz+3, c_purpur)
		-- mast (purpur pillar) at the center, with end rod on top
		for dy = 1, 8 do set(ox, oy+dy, oz, c_purpur_pillar) end
		set(ox, oy+9, oz, c_end_rod)
		-- elytra frame: two obsidian pillars + crying obsidian (loot surrogate)
		set(ox-1, oy+1, oz-2, c_obsidian)
		set(ox+1, oy+1, oz-2, c_obsidian)
		set(ox, oy+1, oz-2, c_chest)  -- contains elytra in MC; chest here
		-- lanterns
		set(ox-3, oy+3, oz, c_end_rod)
		set(ox+3, oy+3, oz, c_end_rod)
	end

	-- === Build the city ===
	-- Base platform
	fill(cx-5, cy-1, cz-5, cx+5, cy, cz+5, c_end_stone)

	-- Base tower: 5x5 (hw=2), 9 tall → roof at cy+9
	local base_top = tower(cx, cy, cz, 2, 9)
	-- doorway
	set(cx, cy+1, cz+2, AIR)
	set(cx, cy+2, cz+2, AIR)
	-- floor divider (2 floors inside)
	fill(cx-2, cy+4, cz-2, cx+2, cy+4, cz+2, c_purpur)
	-- staircase hole
	set(cx, cy+4, cz, AIR)
	set(cx, cy+5, cz, AIR)
	-- chest on top floor
	set(cx, base_top-1, cz, c_chest)

	-- Mid tower to the +X via a bridge at floor 2 height (cy+5)
	local mid_x = cx + 10
	local bridge_y = cy + 5
	bridge(cx+3, bridge_y, cz, "x", 7)  -- bridge from base wall to mid tower
	local mid_top = tower(mid_x, bridge_y, cz, 2, 7)
	-- mid tower doorway facing the bridge
	set(mid_x, bridge_y+1, cz-2, AIR)
	set(mid_x, bridge_y+2, cz-2, AIR)
	-- chest in mid tower
	set(mid_x, bridge_y+5, cz, c_chest)

	-- Top tower to the +Z from mid tower via a bridge
	local top_z = cz + 10
	bridge(mid_x, mid_top+1, cz+3, "z", 7)
	tower(mid_x, mid_top+1, top_z, 2, 7)
	set(mid_x-2, mid_top+2, top_z, AIR)
	set(mid_x-2, mid_top+3, top_z, AIR)

	-- Ship: 12.5% chance, branching off the mid tower at bridge_y + 4
	if pr:next(1, 8) == 1 then
		local ship_x = mid_x + 12
		end_ship(ship_x, bridge_y + 6, cz + 8)
		-- short bridge to the ship
		bridge(mid_x+3, bridge_y+6, cz, "x", 5)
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
local function place_swamp_hut(vm, area, data, cx, cy, cz)
	local function set(x,y,z,cid) if area:containsp({x=x,y=y,z=z}) then data[area:index(x,y,z)]=cid end end
	local function fill(x1,y1,z1,x2,y2,z2,cid) for z=z1,z2 do for y=y1,y2 do for x=x1,x2 do set(x,y,z,cid) end end end end
	-- stilts
	for _,off in ipairs({{-2,-2},{-2,2},{2,-2},{2,2}}) do
		for dy=-2,0 do set(cx+off[1],cy+dy,cz+off[2],c_spruce_log) end
	end
	-- floor
	fill(cx-2,cy+1,cz-2,cx+2,cy+1,cz+2,c_spruce_log)
	fill(cx-2,cy+2,cz-2,cx+2,cy+3,cz+2,core.CONTENT_AIR)
	-- walls
	for y=2,3 do
		for dz=-2,2 do set(cx-2,cy+y,cz+dz,c_oak_wood); set(cx+2,cy+y,cz+dz,c_oak_wood) end
		for dx=-2,2 do set(cx+dx,cy+y,cz-2,c_oak_wood); set(cx+dx,cy+y,cz+2,c_oak_wood) end
	end
	fill(cx-3,cy+4,cz-3,cx+3,cy+4,cz+3,c_oak_wood) -- roof
	-- door + window
	set(cx,cy+2,cz+2,core.CONTENT_AIR)
	set(cx-2,cy+3,cz,c_glass)
	-- witch spawner
	set(cx,cy+2,cz,c_spawner)
end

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
local function place_buried_treasure(vm, area, data, cx, cy, cz)
	local function set(x,y,z,cid) if area:containsp({x=x,y=y,z=z}) then data[area:index(x,y,z)]=cid end end
	set(cx,cy,cz,c_chest)
	-- surround with sand
	set(cx-1,cy,cz,c_sand); set(cx+1,cy,cz,c_sand)
	set(cx,cy,cz-1,c_sand); set(cx,cy,cz+1,c_sand)
end

-- Nether fossil: scattered bone blocks on soul sand.
local function place_nether_fossil(vm, area, data, cx, cy, cz)
	local function set(x,y,z,cid) if area:containsp({x=x,y=y,z=z}) then data[area:index(x,y,z)]=cid end end
	-- skull shape: 3x3 bone block base with rib cage
	for dz=-1,1 do for dx=-1,1 do set(cx+dx,cy,cz+dz,c_bone_block) end end
	set(cx,cy+1,cz-1,c_bone_block); set(cx,cy+1,cz+1,c_bone_block)
	set(cx,cy+2,cz,c_bone_block)
	set(cx-2,cy+1,cz,c_bone_block); set(cx+2,cy+1,cz,c_bone_block)
end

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
core.register_on_feature_placement(function(vm, hits)
	local minp, maxp = vm:get_emerged_area()
	local area = VoxelArea:new({MinEdge = minp, MaxEdge = maxp})
	local data = vm:get_data()
	local modified = false

	-- Minimum tree spacing is now enforced in the C++ engine via
	-- min_spacing=5 on the zone definition (deterministic grid check,
	-- cross-chunk-safe). The per-callback distance tracking is no longer
	-- needed — it couldn't see across chunk boundaries and allowed
	-- overlapping trees at chunk edges.

	for _, hit in ipairs(hits) do
		if hit.zone == "trees" then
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

			core.place_schematic_on_vmanip(vm, place_pos, schem_path, "random",
				nil, false,
				{ place_center_x = true, place_center_y = false,
				  place_center_z = true })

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

			place_desert_well(vm, area, data, hit.x, hit.y, hit.z)
			modified = true

		elseif hit.zone == "nether_fortress" then
			-- Only place on netherrack surface (solid nether ground)
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_netherrack then
				place_nether_fortress(vm, area, data, hit.x, hit.y, hit.z, hit.seed)
				modified = true
			end

		elseif hit.zone == "desert_temple" then
			local pos = { x = hit.x, y = hit.y, z = hit.z }
			local bdata = core.get_biome_data(pos)
			if not bdata then goto next_hit end
			local biome_name = core.get_biome_name(bdata.biome)
			if biome_name ~= "desert" then goto next_hit end
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_sand then goto next_hit end

			place_desert_temple(vm, area, data, hit.x, hit.y, hit.z)
			modified = true

		elseif hit.zone == "ruined_portal" then
			-- Ruined portals appear in any overworld biome on solid ground.
			-- Accept any non-air, non-water surface.
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			local surf_cid = data[surf_idx]
			if surf_cid == core.CONTENT_AIR or surf_cid == c_water
					or surf_cid == core.CONTENT_IGNORE then
				goto next_hit
			end

			place_ruined_portal(vm, area, data, hit.x, hit.y, hit.z)
			modified = true

		elseif hit.zone == "igloo" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_snowblock then goto next_hit end
			place_igloo(vm, area, data, hit.x, hit.y, hit.z)
			modified = true

		elseif hit.zone == "shipwreck" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			local surf_cid = data[surf_idx]
			if surf_cid ~= c_sand and surf_cid ~= c_water then goto next_hit end
			place_shipwreck(vm, area, data, hit.x, hit.y, hit.z, hit.seed)
			modified = true

		elseif hit.zone == "village" then
			-- Villages generate on grass, podzol, or coarse dirt (savanna).
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			local surf_cid = data[surf_idx]
			if surf_cid ~= c_grass and surf_cid ~= c_podzol
					and surf_cid ~= c_coarse_dirt then
				goto next_hit
			end
			place_village(vm, area, data, hit.x, hit.y, hit.z, hit.seed)
			modified = true

		elseif hit.zone == "end_city" then
			-- End cities only place on end stone surface
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_end_stone then goto next_hit end
			place_end_city(vm, area, data, hit.x, hit.y, hit.z, hit.seed)
			modified = true

		elseif hit.zone == "end_spike" then
			-- End spikes are a one-shot global feature: 10 fixed obsidian
			-- pillars around (0,0) on the main end island. Only place from
			-- the chunk that contains the origin; the radial ring is fixed.
			local dist = math.sqrt(hit.x * hit.x + hit.z * hit.z)
			if dist > 48 then goto next_hit end  -- not the main-island chunk
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_end_stone then goto next_hit end
			place_end_spike(vm, area, data, hit.x, hit.y, hit.z)
			modified = true

		elseif hit.zone == "end_gateway" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_end_stone then goto next_hit end
			place_end_gateway(vm, area, data, hit.x, hit.y, hit.z)
			modified = true

		elseif hit.zone == "ocean_monument" then
			-- Ocean monuments place on sand underwater (ocean floor)
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			local surf_cid = data[surf_idx]
			if surf_cid == c_sand then
				place_ocean_monument(vm, area, data, hit.x, hit.y, hit.z)
				modified = true
			end

		elseif hit.zone == "jungle_temple" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_grass then goto next_hit end
			place_jungle_temple(vm, area, data, hit.x, hit.y, hit.z)
			modified = true

		elseif hit.zone == "swamp_hut" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_water or data[surf_idx] == c_grass then
				place_swamp_hut(vm, area, data, hit.x, hit.y, hit.z)
				modified = true
			end

		elseif hit.zone == "pillager_outpost" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_grass or data[surf_idx] == c_podzol then
				place_pillager_outpost(vm, area, data, hit.x, hit.y, hit.z, hit.seed)
				modified = true
			end

		elseif hit.zone == "woodland_mansion" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_grass then
				place_woodland_mansion(vm, area, data, hit.x, hit.y, hit.z, hit.seed)
				modified = true
			end

		elseif hit.zone == "ocean_ruins" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_sand then
				place_ocean_ruins(vm, area, data, hit.x, hit.y, hit.z)
				modified = true
			end

		elseif hit.zone == "buried_treasure" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_sand then
				place_buried_treasure(vm, area, data, hit.x, hit.y, hit.z)
				modified = true
			end

		elseif hit.zone == "bastion_remnant" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_netherrack then
				place_bastion_remnant(vm, area, data, hit.x, hit.y, hit.z, hit.seed)
				modified = true
			end

		elseif hit.zone == "nether_fossil" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_netherrack then
				place_nether_fossil(vm, area, data, hit.x, hit.y, hit.z)
				modified = true
			end
		end
		::next_hit::
	end

	if modified then
		vm:set_data(data)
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
			place_trial_chambers(vm, area, data, cx, cy, cz)
			modified = true
		end
	end

	if modified then
		vm:set_data(data)
	end
end)

core.log("action", "[density_mapgen] mapgen script loaded (full structure suite)")
