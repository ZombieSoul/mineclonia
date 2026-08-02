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
	birch = {
		"/schematics/mcl_core_birch.mts",
	},
	spruce = {
		"/schematics/mcl_core_spruce_1.mts",
		"/schematics/mcl_core_spruce_2.mts",
		"/schematics/mcl_core_spruce_3.mts",
		"/schematics/mcl_core_spruce_4.mts",
		"/schematics/mcl_core_spruce_5.mts",
	},
}

-- Map biome name → list of tree types that can grow there.
-- Empty/missing entry = no trees (desert, beach, mountains, etc).
local biome_trees = {
	forest = { "oak", "birch" },
	plains = { "oak" },
	taiga  = { "spruce" },
	snowy_tundra = { "spruce" },
}

-- place_schematic_on_vmanip needs the game root prepended to schem paths.
-- In the mapgen env, core.get_modpath is available, so use mcl_core's path.
local mcl_core_path = core.get_modpath("mcl_core")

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
local function place_nether_fortress(vm, area, data, cx, cy, cz)
	local function set(x, y, z, cid)
		if area:containsp({x=x, y=y, z=z}) then
			data[area:index(x, y, z)] = cid
		end
	end
	local function fill(x1, y1, z1, x2, y2, z2, cid)
		for z = z1, z2 do
		for y = y1, y2 do
		for x = x1, x2 do
			set(x, y, z, cid)
		end
		end
		end
	end

	-- Clear interior air first (carve out netherrack)
	fill(cx-10, cy+1, cz-3, cx+10, cy+5, cz+3, core.CONTENT_AIR)
	fill(cx-3, cy+1, cz-10, cx+3, cy+5, cz+10, core.CONTENT_AIR)

	-- Floor: nether brick
	fill(cx-10, cy, cz-3, cx+10, cy, cz+3, c_nether_brick)
	fill(cx-3, cy, cz-10, cx+3, cy, cz+10, c_nether_brick)

	-- Ceiling: nether brick
	fill(cx-10, cy+6, cz-3, cx+10, cy+6, cz+3, c_nether_brick)
	fill(cx-3, cy+6, cz-10, cx+3, cy+6, cz+10, c_nether_brick)

	-- Outer walls along the X-corridor (Z=-3 and Z=3)
	for x = cx-10, cx+10 do
		for y = cy+1, cy+5 do
			set(x, y, cz-4, c_nether_brick)
			set(x, y, cz+4, c_nether_brick)
		end
	end
	-- Outer walls along the Z-corridor (X=-3 and X=3)
	for z = cz-10, cz+10 do
		for y = cy+1, cy+5 do
			set(cx-4, y, z, c_nether_brick)
			set(cx+4, y, z, c_nether_brick)
		end
	end

	-- End caps: close off the corridor ends
	for y = cy+1, cy+5 do
		-- X-corridor ends
		set(cx-11, y, cz-3, c_nether_brick)
		set(cx-11, y, cz+3, c_nether_brick)
		set(cx-11, y, cz-2, c_nether_brick)
		set(cx-11, y, cz+2, c_nether_brick)
		set(cx+11, y, cz-3, c_nether_brick)
		set(cx+11, y, cz+3, c_nether_brick)
		set(cx+11, y, cz-2, c_nether_brick)
		set(cx+11, y, cz+2, c_nether_brick)
		-- Z-corridor ends
		set(cx-3, y, cz-11, c_nether_brick)
		set(cx+3, y, cz-11, c_nether_brick)
		set(cx-2, y, cz-11, c_nether_brick)
		set(cx+2, y, cz-11, c_nether_brick)
		set(cx-3, y, cz+11, c_nether_brick)
		set(cx+3, y, cz+11, c_nether_brick)
		set(cx-2, y, cz+11, c_nether_brick)
		set(cx+2, y, cz+11, c_nether_brick)
	end

	-- Doorways (2-high openings at the corridor entrances)
	for dy = 1, 2 do
		-- X-corridor doorways at the end caps
		set(cx-11, cy+dy, cz-1, core.CONTENT_AIR)
		set(cx-11, cy+dy, cz, core.CONTENT_AIR)
		set(cx-11, cy+dy, cz+1, core.CONTENT_AIR)
		set(cx+11, cy+dy, cz-1, core.CONTENT_AIR)
		set(cx+11, cy+dy, cz, core.CONTENT_AIR)
		set(cx+11, cy+dy, cz+1, core.CONTENT_AIR)
		-- Z-corridor doorways
		set(cx-1, cy+dy, cz-11, core.CONTENT_AIR)
		set(cx, cy+dy, cz-11, core.CONTENT_AIR)
		set(cx+1, cy+dy, cz-11, core.CONTENT_AIR)
		set(cx-1, cy+dy, cz+11, core.CONTENT_AIR)
		set(cx, cy+dy, cz+11, core.CONTENT_AIR)
		set(cx+1, cy+dy, cz+11, core.CONTENT_AIR)
	end

	-- Central room: expand the intersection upward
	fill(cx-3, cy+1, cz-3, cx+3, cy+8, cz+3, core.CONTENT_AIR)
	-- Central room floor + ceiling
	fill(cx-3, cy, cz-3, cx+3, cy, cz+3, c_nether_brick)
	fill(cx-3, cy+9, cz-3, cx+3, cy+9, cz+3, c_nether_brick)
	-- Central room walls
	for y = cy+1, cy+8 do
		for z = cz-3, cz+3 do
			set(cx-4, y, z, c_nether_brick)
			set(cx+4, y, z, c_nether_brick)
		end
		for x = cx-3, cx+3 do
			set(x, y, cz-4, c_nether_brick)
			set(x, y, cz+4, c_nether_brick)
		end
	end

	-- Blaze spawner in the center
	set(cx, cy+1, cz, c_spawner)

	-- Glowstone lighting in the central room
	set(cx-2, cy+8, cz-2, c_glowstone)
	set(cx+2, cy+8, cz-2, c_glowstone)
	set(cx-2, cy+8, cz+2, c_glowstone)
	set(cx+2, cy+8, cz+2, c_glowstone)

	-- Lava pools at the corridor ends (Minecraft-style hazard)
	set(cx-10, cy+1, cz, c_nether_lava)
	set(cx+10, cy+1, cz, c_nether_lava)
	set(cx-10, cy+1, cz-1, c_nether_lava)
	set(cx+10, cy+1, cz+1, c_nether_lava)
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
local function place_shipwreck(vm, area, data, cx, cy, cz)
	local function set(x, y, z, cid)
		if area:containsp({x=x, y=y, z=z}) then
			data[area:index(x, y, z)] = cid
		end
	end
	-- Hull: 8x3x4 boat shape, partially broken
	for dz = -2, 1 do
	for dx = -4, 3 do
		-- Bottom of hull
		set(cx+dx, cy, cz+dz, c_oak_wood)
		-- Only place side walls (hull shape)
		if dz == -2 or dz == 1 or dx == -4 or dx == 3 then
			for dy = 1, 2 do
				-- Skip some blocks for a broken look
				if (dx + dz + dy) % 4 ~= 0 then
					set(cx+dx, cy+dy, cz+dz, c_oak_wood)
				end
			end
		end
	end
	end
	-- Mast stump
	set(cx, cy+3, cz, c_oak_wood)
	set(cx, cy+4, cz, c_oak_wood)
	-- Chest with loot
	set(cx+1, cy+1, cz-1, c_chest)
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
local function place_ocean_monument(vm, area, data, cx, cy, cz)
	local function set(x, y, z, cid)
		if area:containsp({x=x, y=y, z=z}) then
			data[area:index(x, y, z)] = cid
		end
	end
	-- Main structure: 16x8x16 prismarine block
	for dz = -8, 7 do
	for dx = -8, 7 do
		-- Only walls (hollow shell)
		local on_edge = math.abs(dx) == 8 or math.abs(dz) == 8
			or dx == -8 or dx == 7 or dz == -8 or dz == 7
		if on_edge then
			for dy = 0, 7 do
				set(cx+dx, cy+dy, cz+dz, c_prismarine)
			end
		end
	end
	end
	-- Floor
	for dz = -8, 7 do
	for dx = -8, 7 do
		set(cx+dx, cy, cz+dz, c_prismarine)
	end
	end
	-- Sea lanterns at corners
	for _, off in ipairs({{-7,0,-7},{6,0,6},{-7,0,6},{6,0,-7}}) do
		set(cx+off[1], cy+1, cz+off[2], c_sea_lantern)
		set(cx+off[1], cy+6, cz+off[2], c_sea_lantern)
	end
	-- Dark prismarine pillars
	for _, off in ipairs({{-7,0,-7},{6,0,6},{-7,0,6},{6,0,-7}}) do
		for dy = 1, 6 do
			if dy ~= 1 and dy ~= 6 then
				set(cx+off[1], cy+dy, cz+off[2], c_prismarine_dark)
			end
		end
	end
	-- Guardian spawner in center
	set(cx, cy+1, cz, c_spawner)
end

-- Village: a cluster of simple houses with grass-path roads and a
-- central well. Villagers are spawned by an ABM (server env).
local function place_village(vm, area, data, cx, cy, cz)
	local function set(x, y, z, cid)
		if area:containsp({x=x, y=y, z=z}) then
			data[area:index(x, y, z)] = cid
		end
	end
	local function fill(x1,y1,z1,x2,y2,z2,cid)
		for z=z1,z2 do for y=y1,y2 do for x=x1,x2 do set(x,y,z,cid) end end end
	end

	-- A village is a cluster of 4-6 houses around a central path.
	-- Each house: 5x4x5, walls = cobble/wood, roof = wood, glass windows.
	local house_positions = {
		{-12, -8}, {-12, 8}, {12, -8}, {12, 8}, {0, -14}, {-14, 0}
	}

	for _, hp in ipairs(house_positions) do
		local hx, hz = cx + hp[1], cz + hp[2]
		-- Clear area and place floor
		fill(hx-2, cy, hz-2, hx+2, cy, hz+2, c_oak_planks)
		fill(hx-2, cy+1, hz-2, hx+2, cy+3, hz+2, core.CONTENT_AIR)

		-- Walls: cobble
		for dy = 1, 3 do
			for dz = -2, 2 do
				set(hx-2, cy+dy, hz+dz, c_cobble)
				set(hx+2, cy+dy, hz+dz, c_cobble)
			end
			for dx = -2, 2 do
				set(hx+dx, cy+dy, hz-2, c_cobble)
				set(hx+dx, cy+dy, hz+2, c_cobble)
			end
		end

		-- Windows: glass at eye level
		set(hx-2, cy+2, hz, c_glass)
		set(hx+2, cy+2, hz, c_glass)
		set(hx, cy+2, hz-2, c_glass)
		set(hx, cy+2, hz+2, c_glass)

		-- Doorway
		set(hx, cy+1, hz+2, core.CONTENT_AIR)
		set(hx, cy+2, hz+2, core.CONTENT_AIR)

		-- Roof: wood planks
		fill(hx-3, cy+4, hz-3, hx+3, cy+4, hz+3, c_oak_wood)
		-- Roof overhang corners removed for a simpler look
		set(hx-3, cy+4, hz-3, core.CONTENT_AIR)
		set(hx+3, cy+4, hz-3, core.CONTENT_AIR)
		set(hx-3, cy+4, hz+3, core.CONTENT_AIR)
		set(hx+3, cy+4, hz+3, core.CONTENT_AIR)

		-- Torch inside
		set(hx, cy+3, hz, c_torch)

		-- Chest with basic loot
		set(hx-1, cy+1, hz-1, c_chest)
	end

	-- Central well (same as desert well but with cobble)
	fill(cx-1, cy, cz-1, cx+1, cy, cz+1, c_cobble)
	set(cx, cy+1, cz, c_water)
	for dy = 1, 4 do
		for _, off in ipairs({{-1,-1},{-1,1},{1,-1},{1,1}}) do
			set(cx+off[1], cy+dy, cz+off[2], c_cobble)
		end
	end
	for dz = -1, 1 do
	for dx = -1, 1 do
		if not (dx==0 and dz==0) then
			set(cx+dx, cy+4, cz+dz, c_cobble)
		end
	end
	end

	-- Grass path roads connecting houses
	for _, hp in ipairs(house_positions) do
		local hx, hz = cx + hp[1], cz + hp[2]
		-- Path from house to center
		local dx = (hx > cx) and -1 or (hx < cx) and 1 or 0
		local dz = (hz > cz) and -1 or (hz < cz) and 1 or 0
		local px, pz = hx + dx * 3, hz + dz * 3
		-- Walk toward center
		while math.abs(px - cx) > 2 or math.abs(pz - cz) > 2 do
			set(px, cy, pz, c_grass_path)
			if px < cx then px = px + 1 elseif px > cx then px = px - 1 end
			if pz < cz then pz = pz + 1 elseif pz > cz then pz = pz - 1 end
		end
	end

	-- Lamp posts (fence + torch) at road corners
	for _, lp in ipairs({{-6,0},{6,0},{0,-6},{0,6}}) do
		set(cx+lp[1], cy+1, cz+lp[2], c_fence)
		set(cx+lp[1], cy+2, cz+lp[2], c_fence)
		set(cx+lp[1], cy+3, cz+lp[2], c_fence)
		set(cx+lp[1], cy+4, cz+lp[2], c_torch)
	end
end

-- Ancient city: deep underground structure with sculk floor, loot
-- chests, and a reinforced deepslate center.
local function place_ancient_city(vm, area, data, cx, cy, cz)
	local function set(x, y, z, cid)
		if area:containsp({x=x, y=y, z=z}) then
			data[area:index(x, y, z)] = cid
		end
	end
	local function fill(x1,y1,z1,x2,y2,z2,cid)
		for z=z1,z2 do for y=y1,y2 do for x=x1,x2 do set(x,y,z,cid) end end end
	end

	-- Main hall: 16x8x16, carved out of deepslate
	fill(cx-8, cy, cz-8, cx+8, cy+8, cz+8, core.CONTENT_AIR)

	-- Floor: sculk
	fill(cx-8, cy, cz-8, cx+8, cy, cz+8, c_sculk)

	-- Walls: deepslate
	for y = cy+1, cy+8 do
		for z = cz-8, cz+8 do
			set(cx-9, y, z, c_deepslate)
			set(cx+9, y, z, c_deepslate)
		end
		for x = cx-8, cx+8 do
			set(x, y, cz-9, c_deepslate)
			set(x, y, cz+9, c_deepslate)
		end
	end
	-- Ceiling
	fill(cx-9, cy+9, cz-9, cx+9, cy+9, cz+9, c_deepslate)

	-- Central pillar: reinforced deepslate (indestructible)
	fill(cx-1, cy+1, cz-1, cx+1, cy+4, cz+1, c_deepslate_reinf)

	-- Loot chests
	set(cx-5, cy+1, cz-5, c_chest)
	set(cx+5, cy+1, cz-5, c_chest)
	set(cx-5, cy+1, cz+5, c_chest)
	set(cx+5, cy+1, cz+5, c_chest)

	-- Sculk catalysts (atmospheric)
	set(cx-4, cy+1, cz, c_sculk_catalyst)
	set(cx+4, cy+1, cz, c_sculk_catalyst)

	-- Soul sand patches (spooky lighting)
	set(cx, cy+1, cz-6, c_sand) -- placeholder for soul sand if available
end

-- End city: a tower structure made of purpur and end stone, with
-- end rod lighting and a loot chest at the top.
local function place_end_city(vm, area, data, cx, cy, cz)
	local function set(x, y, z, cid)
		if area:containsp({x=x, y=y, z=z}) then
			data[area:index(x, y, z)] = cid
		end
	end
	local function fill(x1,y1,z1,x2,y2,z2,cid)
		for z=z1,z2 do for y=y1,y2 do for x=x1,x2 do set(x,y,z,cid) end end end
	end

	-- Base platform: end stone + purpur
	fill(cx-4, cy, cz-4, cx+4, cy, cz+4, c_end_stone)
	fill(cx-4, cy-1, cz-4, cx+4, cy-1, cz+4, c_end_stone)

	-- Main tower: 5x5 purpur, 8 blocks tall
	fill(cx-2, cy+1, cz-2, cx+2, cy+8, cz+2, core.CONTENT_AIR)
	-- Tower walls
	for y = cy+1, cy+8 do
		for z = -2, 2 do
			set(cx-3, y, cz+z, c_purpur)
			set(cx+3, y, cz+z, c_purpur)
		end
		for x = -2, 2 do
			set(cx+x, y, cz-3, c_purpur)
			set(cx+x, y, cz+3, c_purpur)
		end
	end
	-- Floor + roof
	fill(cx-3, cy, cz-3, cx+3, cy, cz+3, c_purpur)
	fill(cx-3, cy+9, cz-3, cx+3, cy+9, cz+3, c_purpur)

	-- Purpur pillars at corners
	for _, off in ipairs({{-2,-2},{-2,2},{2,-2},{2,2}}) do
		for dy = 1, 8 do
			set(cx+off[1], cy+dy, cz+off[2], c_purpur_pillar)
		end
	end

	-- End rods (lighting) on the corners of the roof
	for _, off in ipairs({{-3,-3},{-3,3},{3,-3},{3,3}}) do
		set(cx+off[1], cy+10, cz+off[2], c_end_rod)
	end

	-- Doorway
	set(cx, cy+1, cz+3, core.CONTENT_AIR)
	set(cx, cy+2, cz+3, core.CONTENT_AIR)

	-- Loot chest on the top floor
	set(cx, cy+8, cz, c_chest)

	-- Second smaller tower (bridge connection)
	local bx = cx + 6
	fill(bx-1, cy+3, cz-1, bx+1, cy+6, cz+1, core.CONTENT_AIR)
	for y = cy+3, cy+6 do
		set(bx-2, y, cz-1, c_purpur)
		set(bx-2, y, cz+1, c_purpur)
		set(bx+2, y, cz-1, c_purpur)
		set(bx+2, y, cz+1, c_purpur)
		set(bx-2, y, cz, c_purpur)
		set(bx+2, y, cz, c_purpur)
	end
	fill(bx-2, cy+2, cz-2, bx+2, cy+2, cz+2, c_purpur)
	fill(bx-2, cy+7, cz-2, bx+2, cy+7, cz+2, c_purpur)
	-- Bridge between towers
	fill(cx+3, cy+4, cz, bx-3, cy+4, cz, c_purpur)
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

-- Pillager outpost: tall dark oak watchtower.
local function place_pillager_outpost(vm, area, data, cx, cy, cz)
	local function set(x,y,z,cid) if area:containsp({x=x,y=y,z=z}) then data[area:index(x,y,z)]=cid end end
	local function fill(x1,y1,z1,x2,y2,z2,cid) for z=z1,z2 do for y=y1,y2 do for x=x1,x2 do set(x,y,z,cid) end end end end
	-- base platform
	fill(cx-3,cy,cz-3,cx+3,cy,cz+3,c_dark_oak_wood)
	-- tower: 4x4, 12 blocks tall
	fill(cx-2,cy+1,cz-2,cx+2,cy+12,cz+2,core.CONTENT_AIR)
	for y=1,12 do
		for dz=-2,2 do set(cx-3,cy+y,cz+dz,c_dark_oak_wood); set(cx+3,cy+y,cz+dz,c_dark_oak_wood) end
		for dx=-2,2 do set(cx+dx,cy+y,cz-3,c_dark_oak_wood); set(cx+dx,cy+y,cz+3,c_dark_oak_wood) end
	end
	fill(cx-3,cy+1,cz-3,cx+3,cy+1,cz+3,c_dark_oak_wood) -- floor
	fill(cx-4,cy+13,cz-4,cx+4,cy+13,cz+4,c_dark_oak_wood) -- roof
	-- windows
	for y=4,10,3 do set(cx,cy+y,cz+3,c_glass); set(cx,cy+y,cz-3,c_glass) end
	-- pillager spawner at top
	set(cx,cy+12,cz,c_spawner)
	-- chest
	set(cx-2,cy+2,cz-2,c_chest)
end

-- Woodland mansion: large dark oak structure.
local function place_woodland_mansion(vm, area, data, cx, cy, cz)
	local function set(x,y,z,cid) if area:containsp({x=x,y=y,z=z}) then data[area:index(x,y,z)]=cid end end
	local function fill(x1,y1,z1,x2,y2,z2,cid) for z=z1,z2 do for y=y1,y2 do for x=x1,x2 do set(x,y,z,cid) end end end end
	-- Main hall: 20x8x12
	fill(cx-10,cy,cz-6,cx+10,cy,cz+6,c_dark_oak_wood) -- floor
	fill(cx-10,cy+1,cz-6,cx+10,cy+8,cz+6,core.CONTENT_AIR) -- clear
	-- walls
	for y=1,8 do
		for dz=-6,6 do set(cx-10,cy+y,cz+dz,c_dark_oak_wood); set(cx+10,cy+y,cz+dz,c_dark_oak_wood) end
		for dx=-10,10 do set(cx+dx,cy+y,cz-6,c_dark_oak_wood); set(cx+dx,cy+y,cz+6,c_dark_oak_wood) end
	end
	fill(cx-11,cy+9,cz-7,cx+11,cy+9,cz+7,c_dark_oak_wood) -- roof
	-- door
	set(cx,cy+1,cz+6,core.CONTENT_AIR); set(cx,cy+2,cz+6,core.CONTENT_AIR)
	-- windows
	for _,dx in ipairs({-8,-4,4,8}) do set(cx+dx,cy+3,cz+6,c_glass); set(cx+dx,cy+3,cz-6,c_glass) end
	-- interior pillars
	for _,off in ipairs({{-7,-3},{-7,3},{7,-3},{7,3}}) do
		for dy=1,7 do set(cx+off[1],cy+dy,cz+off[2],c_dark_oak_log) end
	end
	-- evoker spawner + chests
	set(cx,cy+1,cz,c_spawner)
	set(cx-9,cy+1,cz-5,c_chest); set(cx+9,cy+1,cz+5,c_chest)
	set(cx-9,cy+1,cz+5,c_chest); set(cx+9,cy+1,cz-5,c_chest)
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
local function place_bastion_remnant(vm, area, data, cx, cy, cz)
	local function set(x,y,z,cid) if area:containsp({x=x,y=y,z=z}) then data[area:index(x,y,z)]=cid end end
	local function fill(x1,y1,z1,x2,y2,z2,cid) for z=z1,z2 do for y=y1,y2 do for x=x1,x2 do set(x,y,z,cid) end end end end
	-- Main hall: 12x6x12
	fill(cx-6,cy,cz-6,cx+6,cy,cz+6,c_blackstone)
	fill(cx-6,cy+1,cz-6,cx+6,cy+6,cz+6,core.CONTENT_AIR)
	for y=1,6 do
		for dz=-6,6 do set(cx-7,cy+y,cz+dz,c_blackstone); set(cx+7,cy+y,cz+dz,c_blackstone) end
		for dx=-6,6 do set(cx+dx,cy+y,cz-7,c_blackstone); set(cx+dx,cy+y,cz+7,c_blackstone) end
	end
	fill(cx-8,cy+7,cz-8,cx+8,cy+7,cz+8,c_blackstone) -- roof
	-- basalt pillars
	for _,off in ipairs({{-5,-5},{-5,5},{5,-5},{5,5}}) do
		for dy=1,5 do set(cx+off[1],cy+dy,cz+off[2],c_basalt) end
	end
	-- piglin brute spawner + chests
	set(cx,cy+1,cz,c_spawner)
	set(cx-5,cy+1,cz-5,c_chest); set(cx+5,cy+1,cz+5,c_chest)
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

	for _, hit in ipairs(hits) do
		if hit.zone == "trees" then
			local pos = { x = hit.x, y = hit.y, z = hit.z }
			local bdata = core.get_biome_data(pos)
			if not bdata then goto next_hit end
			local biome_name = core.get_biome_name(bdata.biome)
			if not biome_name then goto next_hit end
			local tree_types = biome_trees[biome_name]
			if not tree_types or #tree_types == 0 then goto next_hit end

			local pr = PseudoRandom(hit.seed % 1000000)
			local tree_type = tree_types[pr:next(1, #tree_types)]
			local schem = pick_schematic(tree_type, hit.seed)
			if not schem then goto next_hit end

			core.place_schematic_on_vmanip(vm, pos, schem, "random",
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
				place_nether_fortress(vm, area, data, hit.x, hit.y, hit.z)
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
			place_shipwreck(vm, area, data, hit.x, hit.y, hit.z)
			modified = true

		elseif hit.zone == "village" then
			-- Villages generate on grass or podzol (not sand, water, or snow)
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			local surf_cid = data[surf_idx]
			if surf_cid ~= c_grass and surf_cid ~= c_podzol then
				goto next_hit
			end
			place_village(vm, area, data, hit.x, hit.y, hit.z)
			modified = true

		elseif hit.zone == "end_city" then
			-- End cities only place on end stone surface
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_end_stone then goto next_hit end
			place_end_city(vm, area, data, hit.x, hit.y, hit.z)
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
				place_pillager_outpost(vm, area, data, hit.x, hit.y, hit.z)
				modified = true
			end

		elseif hit.zone == "woodland_mansion" then
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] == c_grass then
				place_woodland_mansion(vm, area, data, hit.x, hit.y, hit.z)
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
				place_bastion_remnant(vm, area, data, hit.x, hit.y, hit.z)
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
			place_ancient_city(vm, area, data, cx, cy, cz)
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
