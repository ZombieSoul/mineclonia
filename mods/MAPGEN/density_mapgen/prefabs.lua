-- prefabs.lua — blueprint definitions for all structure pieces.
--
-- Each blueprint is a layered ASCII grid. Layers are listed bottom-to-top
-- (y=0 = ground/floor level). Characters map to nodes via a shared palette.
--
-- This file uses the global `blueprints` table exported by blueprint.lua.
-- Files in the same mod load alphabetically: blueprint.lua loads before
-- prefabs.lua, so the global is ready.

local blueprints = _G.blueprints

----------------------------------------------------------------------
-- Shared palettes
----------------------------------------------------------------------

-- Plains village palette (oak + cobble, matching MC blueprints)
-- Directional stairs use {name=, p2=} entries. facedir param2:
--   0=east  1=west  2=north(-Z)  3=south(+Z)
local VILLAGE = {
	L = "mcl_trees:tree_oak",      -- log corners
	C = "mcl_core:cobble",          -- cobble walls
	P = "mcl_trees:wood_oak",       -- planks (floor/filler)
	S = "mcl_stairs:stair_oak",     -- oak stairs (generic, p2=0)
	-- Directional stairs for roofs (facedir = direction the step ascends).
	-- Luanti facedir: 0=north(-Z), 1=east(+X), 2=south(+Z), 3=west(-X).
	-- "^" on the north edge of a roof should ascend SOUTH (toward center) = p2=2
	-- "v" on the south edge should ascend NORTH (toward center) = p2=0
	-- "<" on the west edge should ascend EAST (toward center) = p2=1
	-- ">" on the east edge should ascend WEST (toward center) = p2=3
	["^"] = {name="mcl_stairs:stair_oak", p2=2},  -- north edge, slopes up south
	["v"] = {name="mcl_stairs:stair_oak", p2=0},  -- south edge, slopes up north
	["<"] = {name="mcl_stairs:stair_oak", p2=1},  -- west edge, slopes up east
	[">"] = {name="mcl_stairs:stair_oak", p2=3},  -- east edge, slopes up west
	W = "mcl_panes:pane_natural",   -- glass pane windows
	F = "mcl_fences:oak_fence",     -- fence (table leg, railing)
	T = "mcl_torches:torch",         -- torch
	B = "mcl_beds:bed_white_bottom", -- bed (white)
	H = "mcl_farming:hay_block",     -- hay bale
	X = "mcl_chests:chest",          -- chest
	G = "mcl_furnaces:furnace",      -- furnace
	M = "mcl_smoker:smoker",         -- smoker
	K = "mcl_grindstone:grindstone", -- grindstone
	R = "mcl_books:bookshelf",       -- bookshelf
	E = "mcl_lectern:lectern",       -- lectern
	V = "mcl_core:lava_source",      -- lava (forge)
	N = "mcl_core:stone_smooth",     -- smooth stone (counter)
	O = "mcl_core:stonebrick",       -- stone bricks
	Q = "mcl_walls:cobble",          -- cobblestone wall (chimney cap)
	[" "] = "air",
	["."] = nil,                     -- skip (don't touch existing blocks)
}

----------------------------------------------------------------------
-- Village Buildings
----------------------------------------------------------------------

-- Small House 1: 5×5 footprint, log corners + cobble, pyramid roof, 1 bed.
-- Matches Plains Small House 1 blueprint.
-- Roof uses directional stairs: ^ = north slope, v = south slope,
-- < = west slope, > = east slope.
blueprints.register("village/small_house_1", {
	palette = VILLAGE,
	layers = {
		-- Y=6: roof peak
		{y=6, rows={
			"..PPP..",
		}},
		-- Y=5: roof ring (directional stairs facing outward)
		{y=5, rows={
			".^^^^^.",
			"<PPPPP>",
			"<PPPPP>",
			"<PPPPP>",
			".vvvvv.",
		}},
		-- Y=3: upper walls + windows
		{y=3, rows={
			"LCWCWCL",
			".......",
			"LCWCWCL",
		}},
		-- Y=2: lower walls + door + window + interior
		{y=2, rows={
			"LCWCWCL",
			"...T...",  -- torch on back wall
			"LC.. CL",  -- door gap in front
		}},
		-- Y=1: interior floor level
		{y=1, rows={
			".......",
			"..B....",  -- bed
			".......",
		}},
		-- Y=0: floor
		{y=0, rows={
			"PPPPPPP",
			"PPPPPPP",
			"PPPPPPP",
		}},
	},
})

-- Small House 2: 5×5, planks upper, terracotta-like variant.
-- Uses same shape but different palette to look distinct.
blueprints.register("village/small_house_2", {
	palette = {
		L = "mcl_trees:tree_oak",
		C = "mcl_core:cobble",
		P = "mcl_trees:wood_oak",
		S = "mcl_stairs:stair_oak",
		W = "mcl_panes:pane_natural",
		T = "mcl_torches:torch",
		B = "mcl_farming:hay_block",  -- yellow bed surrogate (hay = yellow tint)
		[" "] = "air",
		["."] = nil,
	},
	layers = {
		{y=6, rows={"..PPP.."}},
		{y=5, rows={
			".^^^^^.",
			"<PPPPP>",
			"<PPPPP>",
			"<PPPPP>",
			".vvvvv.",
		}},
		{y=3, rows={
			"LPWCWPL",
			".......",
			"LPWCWPL",
		}},
		{y=2, rows={
			"LPWCWPL",
			"...T...",
			"LP.. PL",
		}},
		{y=1, rows={
			".......",
			"..B....",
			".......",
		}},
		{y=0, rows={
			"PPPPPPP",
			"PPPPPPP",
			"PPPPPPP",
		}},
	},
})

-- Medium House: 7×5, gable roof, 2 beds, table, chimney.
-- Gable runs along X axis (roof rows are Z-lines).
blueprints.register("village/medium_house", {
	palette = VILLAGE,
	layers = {
		-- Y=6: gable roof peak
		{y=6, rows={
			"PPPPPPP",
			"PPPPPPP",
			"PPPPPPP",
		}},
		-- Y=5: gable slopes (north face ^, south face v)
		{y=5, rows={
			"^^^^^^^",
			".......",
			"vvvvvvv",
		}},
		-- Y=4: upper wall + chimney
		{y=4, rows={
			"LPWCWCL",
			".......",
			"LPWCWCL",
		}},
		-- Y=3: mid wall + windows
		{y=3, rows={
			"LCWCWCL",
			"...T...",
			"LCWCWCL",
		}},
		-- Y=2: lower wall + door
		{y=2, rows={
			"LCWCWCL",
			".......",
			"LC.. CL",
		}},
		-- Y=1: interior (2 beds + table)
		{y=1, rows={
			".B...B.",  -- beds on either side
			"...F...",  -- table leg
			".......",
		}},
		-- Y=0: floor
		{y=0, rows={
			"PPPPPPP",
			"PPPPPPP",
			"PPPPPPP",
		}},
	},
})

-- Butcher Shop: 5×3, smoker, counter, fenced yard with hay.
blueprints.register("village/butcher_shop", {
	palette = VILLAGE,
	layers = {
		-- Y=5: chimney cap
		{y=5, rows={
			"...Q...",
		}},
		-- Y=4: gable roof
		{y=4, rows={
			"^^^^^^^",
			"...C...",  -- chimney through roof
			"vvvvvvv",
		}},
		-- Y=3: upper walls
		{y=3, rows={
			"LCWCWCL",
			".......",
			"LCWCWCL",
		}},
		-- Y=2: walls + door + window
		{y=2, rows={
			"LCWCWCL",
			"..M.N..",  -- smoker + stone counter
			"LC.. CL",  -- door
		}},
		-- Y=1: interior floor
		{y=1, rows={
			".......",
			".......",
			".......",
		}},
		-- Y=0: floor
		{y=0, rows={
			"PPPPPPP",
			"PPPPPPP",
			"PPPPPPP",
		}},
	},
})

-- Library: 5×3, 2 floors, bookshelves, lectern, balcony.
blueprints.register("village/library", {
	palette = VILLAGE,
	layers = {
		-- Y=7: gable peak
		{y=7, rows={
			"PPPPP",
		}},
		-- Y=6: gable slopes
		{y=6, rows={
			"^^^^^",
			".....",
			"vvvvv",
		}},
		-- Y=5: upper floor walls + window + railing
		{y=5, rows={
			"LPWCPL",
			"...F..",  -- balcony railing
			"LPWCPL",
		}},
		-- Y=4: second floor (bookshelves + chest)
		{y=4, rows={
			"PPPPPP",
			"PRXXRP",  -- bookshelves + chest
			"PPPPPP",
		}},
		-- Y=3: upper ground floor walls
		{y=3, rows={
			"LCWCCL",
			".......",
			"LCWCCL",
		}},
		-- Y=2: walls + door + bookshelves
		{y=2, rows={
			"LCRCCL",
			"..E...",  -- lectern
			"LC.. CL",  -- door
		}},
		-- Y=1: ground floor interior (bookshelves along walls)
		{y=1, rows={
			".RRRR.",
			"R....R",
			".RRRR.",
		}},
		-- Y=0: floor
		{y=0, rows={
			"PPPPPP",
			"PPPPPP",
			"PPPPPP",
		}},
	},
})

-- Weaponsmith: 5×3, furnaces, grindstone, lava forge, chimney.
blueprints.register("village/weaponsmith", {
	palette = VILLAGE,
	layers = {
		-- Y=5: chimney cap
		{y=5, rows={
			"...Q...",
		}},
		-- Y=4: gable roof
		{y=4, rows={
			"^^^^^^^",
			"...C...",  -- chimney
			"vvvvvvv",
		}},
		-- Y=3: upper walls; C above the forge lava caps it so the fire ABM
		-- can't ignite the building on chunk load
		{y=3, rows={
			"LCWCWCL",
			"LCWCWCL",
			"LCWCWCL",
		}},
		-- Y=2: walls + door + furnaces + grindstone + forge
		{y=2, rows={
			"LCWCWCL",
			"GVK.NX.",  -- lava, grindstone, counter, chest
			"LC.. CL",  -- door
		}},
		-- Y=1: interior
		{y=1, rows={
			".......",
			".......",
			".......",
		}},
		-- Y=0: floor (cobble — forge building)
		{y=0, rows={
			"CCCCCCC",
			"CCCCCCC",
			"CCCCCCC",
		}},
	},
})

----------------------------------------------------------------------
-- Village Utilities (well, lamp post, meeting point)
----------------------------------------------------------------------

-- Village well: 3×3 cobble structure with water center
blueprints.register("village/well", {
	palette = VILLAGE,
	layers = {
		{y=4, rows={"CCC", "CCC", "CCC"}},
		{y=3, rows={"C.C", "...", "C.C"}},
		{y=2, rows={"C.C", "...", "C.C"}},
		{y=1, rows={"CWC", "...", "CWC"}},
		{y=0, rows={"CCC", "C C", "CCC"}},
	},
})

-- Lamp post: fence + lantern
blueprints.register("village/lamp_post", {
	palette = {
		F = "mcl_fences:oak_fence",
		J = "mcl_lanterns:lantern_floor",
		["."] = nil,
	},
	layers = {
		{y=4, rows={"J"}},
		{y=3, rows={"F"}},
		{y=2, rows={"F"}},
		{y=1, rows={"F"}},
	},
})

----------------------------------------------------------------------
-- Small surface structures (Phase 2 migration: these replace the
-- hand-coded place_* functions in mapgen.lua; geometry matches the
-- procedural originals)
----------------------------------------------------------------------

-- Desert well: 3×3 sandstone ring, 4 tall, water inside (was place_desert_well)
blueprints.register("desert_well", {
	palette = {
		S = "mcl_core:sandstone",
		W = "mcl_core:water_source",
		[" "] = "air",
		["."] = nil,
	},
	layers = {
		-- y4: cap ring (open center)
		{y=4, rows={"SSS","S.S","SSS"}},
		-- y3..y1: corner posts, water column in the middle
		{y=3, rows={"S.S","...","S.S"}},
		{y=2, rows={"S.S","...","S.S"}},
		{y=1, rows={"S.S",".W.","S.S"}},
		-- y0: base slab
		{y=0, rows={"SSS","SSS","SSS"}},
	},
})

-- Igloo: 5×5 snow dome with a south doorway (was place_igloo)
blueprints.register("igloo", {
	palette = {
		S = "mcl_core:snowblock",
		[" "] = "air",
		["."] = nil,
	},
	layers = {
		-- y3: 3×3 cap
		{y=3, rows={".....",".SSS.",".SSS.",".SSS.","....."}},
		-- y2: ring wall + doorway (gap in the south wall)
		{y=2, rows={"SSSSS","S...S","S...S","S...S","SS.SS"}},
		-- y1: ring wall + doorway
		{y=1, rows={"SSSSS","S...S","S...S","S...S","SS.SS"}},
		-- y0: floor slab
		{y=0, rows={"SSSSS","SSSSS","SSSSS","SSSSS","SSSSS"}},
	},
})

-- Swamp hut: 5×5 spruce hut on stilts, witch spawner (was place_swamp_hut)
blueprints.register("swamp_hut", {
	palette = {
		L = "mcl_trees:tree_spruce",   -- spruce log (stilts + floor)
		P = "mcl_trees:tree_oak",      -- oak walls + roof (matches original)
		G = "mcl_core:glass",          -- window
		S = "mcl_mobspawners:spawner", -- witch spawner
		[" "] = "air",
		["."] = nil,
	},
	layers = {
		-- y4: 7×7 roof slab
		{y=4, rows={"PPPPPPP","PPPPPPP","PPPPPPP","PPPPPPP","PPPPPPP","PPPPPPP","PPPPPPP"}},
		-- y3: walls, window in the west wall
		{y=3, rows={"WWWWW","G...W","W...W","W...W","WWWWW"}},
		-- y2: walls, spawner center, door gap in the south wall
		{y=2, rows={"WWWWW","W...W","W.S.W","W...W","WW.WW"}},
		-- y1: floor slab
		{y=1, rows={"LLLLL","LLLLL","LLLLL","LLLLL","LLLLL"}},
		-- y0..y-2: stilts at the corners
		{y=0,  rows={"L...L",".....",".....",".....","L...L"}},
		{y=-1, rows={"L...L",".....",".....",".....","L...L"}},
		{y=-2, rows={"L...L",".....",".....",".....","L...L"}},
	},
})

-- Desert temple: 11×11 hollow sandstone pyramid with a booby-trapped
-- loot chamber underneath (was place_desert_temple). The tiers are
-- symmetric rings, so they're generated here — data-driven but immune
-- to ASCII authoring slips.
local function temple_rows(half_width, solid)
	-- half_width: ring half-size (0 = apex). solid=true fills the whole
	-- 11×11 (the base slab). Cells outside the tier are "." (untouched
	-- terrain); tier edges are S; tier interiors are air; the four corner
	-- posts (±5,±5) run the full height.
	local rows = {}
	for z = -5, 5 do
		local row = {}
		for x = -5, 5 do
			local ax, az = math.abs(x), math.abs(z)
			local c
			if solid then
				c = "S"
			elseif ax == 5 and az == 5 then
				c = "S"
			elseif half_width == 0 then
				c = "."
			elseif ax <= half_width and az <= half_width then
				c = (ax == half_width or az == half_width) and "S" or " "
			else
				c = "."
			end
			row[#row + 1] = c
		end
		rows[#rows + 1] = table.concat(row)
	end
	return rows
end

blueprints.register("desert_temple", {
	palette = {
		S = "mcl_core:sandstone",
		C = "mcl_chests:chest",
		T = "mcl_tnt:tnt",
		[" "] = "air",
		["."] = nil,
	},
	layers = {
		-- y6: corner posts only
		{y=6, rows=temple_rows(0)},
		-- y5..y1: hollow tiers, tapering (apex at y5 is the single center block)
		{y=5, rows=temple_rows(0)},
		{y=4, rows=temple_rows(1)},
		{y=3, rows=temple_rows(2)},
		{y=2, rows=temple_rows(3)},
		{y=1, rows=temple_rows(4)},
		-- y0: solid base
		{y=0, rows=temple_rows(5, true)},
		-- y-1..y-2: hidden chamber (carved air under the floor)
		{y=-1, rows={".....",".....",".....",".....","....."}},
		{y=-2, rows={".....",".....",".....",".....","....."}},
		-- y-3: chamber floor with chest + TNT traps
		{y=-3, rows={".....",".T.C.",".....",".T...","....."}},
	},
})

-- Ruined portal: broken obsidian frame on a stone pad (was place_ruined_portal)
blueprints.register("ruined_portal", {
	palette = {
		O = "mcl_core:obsidian",
		S = "mcl_core:stone",
		["."] = nil,
	},
	layers = {
		-- y4..y1: frame rows (missing blocks = the ruined look)
		{y=4, rows={"O.OO."}},
		{y=2, rows={"O..O."}},
		{y=1, rows={"O...."}},
		-- y0: grounding stone pad
		{y=0, rows={"SSSSS","SSSSS","SSSSS"}},
	},
})

-- Buried treasure: chest sunk into sand (was place_buried_treasure)
blueprints.register("buried_treasure", {
	palette = {
		S = "mcl_core:sand",
		C = "mcl_chests:chest",
		["."] = nil,
	},
	layers = {
		{y=0, rows={".S.","SCS",".S."}},
	},
})

-- Nether fossil: bone rib cage on soul sand (was place_nether_fossil)
blueprints.register("nether_fossil", {
	palette = {
		B = "mcl_core:bone_block",
		["."] = nil,
	},
	layers = {
		{y=2, rows={".....",".....","..B..",".....","....."}},
		{y=1, rows={"..B..","B...B",".....","..B..","....."}},
		{y=0, rows={".BBB.",".BBB.",".BBB.",".....","....."}},
	},
})

----------------------------------------------------------------------
-- Phase 3: composite-structure PIECES. The fortress and end city are
-- assembled procedurally (arm growth, PRNG endpoint choice) from these
-- reusable pieces, matching Minecraft's piece-based generation.
----------------------------------------------------------------------

-- Nether fortress palette
local FORTRESS = {
	N = "mcl_nether:nether_brick",
	F = "mcl_fences:nether_brick_fence",
	L = "mcl_nether:nether_lava_source",
	G = "mcl_nether:glowstone",
	S = "mcl_mobspawners:spawner",
	W = "mcl_nether:nether_wart",
	D = "mcl_nether:soul_sand",
	C = "mcl_chests:chest",
	[" "] = "air",
	["."] = nil,
}

-- Hub room: 7×7, floor/ceiling/walls, doorways on all four faces,
-- lava well in the middle, glowstone lighting.
blueprints.register("fortress/hub", {
	palette = FORTRESS,
	layers = {
		{y=6, rows={
			"NNNNNNN",
			"NNGNNNN",
			"NNNNNNN",
			"NNNGNNN",
			"NNNNNNN",
			"NNNNNGN",
			"NNNNNNN"}},
		{y=5, rows={
			"NNNNNNN","N.....N","N.....N","N.....N","N.....N","N.....N","NNNNNNN"}},
		{y=4, rows={
			"NNNNNNN","N.....N","N.....N","N.....N","N.....N","N.....N","NNNNNNN"}},
		{y=3, rows={
			"NNNNNNN","N.....N","N.....N","N.....N","N.....N","N.....N","NNNNNNN"}},
		{y=2, rows={
			"NN   NN","N.....N","       ","       ","       ","N.....N","NN   NN"}},
		{y=1, rows={
			"NN   NN","N.....N","  LLL  ","  LLL  ","  LLL  ","N.....N","NN   NN"}},
		{y=0, rows={
			"NNNNNNN","NNNNNNN","NNNNNNN","NNNNNNN","NNNNNNN","NNNNNNN","NNNNNNN"}},
	},
})

-- Corridor segment: 5 wide, 4 long, runs along +X at rotation 0
-- (90° rotates it to run along Z). Open ends so segments tile.
blueprints.register("fortress/corridor", {
	palette = FORTRESS,
	layers = {
		{y=4, rows={"NNNN","NNNN","NNNN","NNNN","NNNN"}},
		{y=3, rows={"NNNN","    ","    ","    ","NNNN"}},
		{y=2, rows={"NNNN","    ","    ","    ","NNNN"}},
		{y=1, rows={"NNNN","    ","    ","    ","NNNN"}},
		{y=0, rows={"NNNN","NNNN","NNNN","NNNN","NNNN"}},
	},
})

-- Blaze platform: 11×11 open-air fenced platform, blaze spawner.
blueprints.register("fortress/blaze_platform", {
	palette = FORTRESS,
	layers = {
		{y=6, rows={
			"N.........N","...........","...........","...........","...........",".....G.....","...........","...........","...........","...........","N.........N"}},
		{y=5, rows={
			"F.........F","           ","           ","           ","           ","           ","           ","           ","           ","           ","F.........F"}},
		{y=4, rows={
			"F.........F","           ","           ","           ","           ","           ","           ","           ","           ","           ","F.........F"}},
		{y=3, rows={
			"F.........F","           ","           ","           ","           ","           ","           ","           ","           ","           ","F.........F"}},
		{y=2, rows={
			"F.........F","           ","           ","           ","           ","           ","           ","           ","           ","           ","F.........F"}},
		{y=1, rows={
			"F.........F","           ","           ","           ","           ","     S     ","           ","           ","           ","           ","F.........F"}},
		{y=0, rows={
			"NNNNNNNNNNN","NNNNNNNNNNN","NNNNNNNNNNN","NNNNNNNNNNN","NNNNNNNNNNN","NNNNNNNNNNN","NNNNNNNNNNN","NNNNNNNNNNN","NNNNNNNNNNN","NNNNNNNNNNN","NNNNNNNNNNN"}},
	},
})

-- Wart garden: soul sand bed with nether wart, nether brick border.
blueprints.register("fortress/wart_garden", {
	palette = FORTRESS,
	layers = {
		{y=1, rows={
			".........","..WWWWW..","..WWWWW..","..WWWWW..","..WWWWW..","..WWWWW..",".........",".........","........."}},
		{y=0, rows={
			"NNNNNNNNN","NDDDDDDDN","NDDDDDDDN","NDDDDDDDN","NDDDDDDDN","NDDDDDDDN","NDDDDDDDN","NDDDDDDDN","NNNNNNNNN"}},
	},
})

-- Dead-end alcove: small platform, loot chest, glowstone.
blueprints.register("fortress/dead_end", {
	palette = FORTRESS,
	layers = {
		{y=3, rows={".....",".....","..G..",".....","....."}},
		{y=1, rows={".....",".....","..C..",".....","....."}},
		{y=0, rows={"NNNNN","NNNNN","NNNNN","NNNNN","NNNNN"}},
	},
})

-- End city palette
local ENDCITY = {
	E = "mcl_end:end_stone",
	P = "mcl_end:purpur_block",
	R = "mcl_end:purpur_pillar",
	r = "mcl_end:end_rod",
	C = "mcl_chests:chest",
	O = "mcl_core:obsidian",
	[" "] = "air",
	["."] = nil,
}

-- Base platform: 11×11 double-thick end stone.
blueprints.register("endcity/base", {
	palette = ENDCITY,
	layers = {
		{y=0,  rows={"EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE"}},
		{y=-1, rows={"EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE","EEEEEEEEEEE"}},
	},
})

-- Base tower: 5×5, 9 tall, two floors, stair hole, chest, south doorway,
-- end rods on the roof corners.
blueprints.register("endcity/tower9", {
	palette = ENDCITY,
	layers = {
		{y=10, rows={"r...r",".....",".....",".....","r...r"}},
		{y=9, rows={"PPPPP","PPPPP","PPPPP","PPPPP","PPPPP"}},
		{y=8, rows={"PPPPP","P...P","P.C.P","P...P","PPPPP"}},
		{y=7, rows={"PPPPP","P...P","P...P","P...P","PPPPP"}},
		{y=6, rows={"PPPPP","P...P","P...P","P...P","PPPPP"}},
		{y=5, rows={"PPPPP","P...P","P   P","P...P","PPPPP"}},
		{y=4, rows={"PPPPP","PPPPP","PP.PP","PPPPP","PPPPP"}},
		{y=3, rows={"PPPPP","P...P","P...P","P...P","PPPPP"}},
		{y=2, rows={"PPPPP","P...P","P...P","P...P","PP.PP"}},
		{y=1, rows={"PPPPP","PRPRP","P...P","PRPRP","PP.PP"}},
		{y=0, rows={"PPPPP","PPPPP","PPPPP","PPPPP","PPPPP"}},
	},
})

-- Mid/top tower: 5×5, 7 tall, single doorway (rotate to face the bridge).
blueprints.register("endcity/tower7", {
	palette = ENDCITY,
	layers = {
		{y=8, rows={"r...r",".....",".....",".....","r...r"}},
		{y=7, rows={"PPPPP","PPPPP","PPPPP","PPPPP","PPPPP"}},
		{y=6, rows={"PPPPP","P...P","P.C.P","P...P","PPPPP"}},
		{y=5, rows={"PPPPP","P...P","P...P","P...P","PPPPP"}},
		{y=4, rows={"PPPPP","P...P","P...P","P...P","PPPPP"}},
		{y=3, rows={"PPPPP","P...P","P...P","P...P","PPPPP"}},
		{y=2, rows={"PPPPP","PRPRP","P...P","PRPRP","PP.PP"}},
		{y=1, rows={"PPPPP","PRPRP","P...P","PRPRP","PP.PP"}},
		{y=0, rows={"PPPPP","PPPPP","PPPPP","PPPPP","PPPPP"}},
	},
})

-- Bridge segment: 7 long, 3 wide, end rod in the middle. Runs +X at
-- rotation 0; 90° rotates it to run along Z.
blueprints.register("endcity/bridge7", {
	palette = ENDCITY,
	layers = {
		{y=1, rows={"...r...","       ","       ","       ","       ","       ","       "}},
		{y=0, rows={"PPP","PPP","PPP","PPP","PPP","PPP","PPP"}},
	},
})

-- End ship: 7×7 hull, mast, elytra chest between obsidian posts.
blueprints.register("endcity/ship", {
	palette = ENDCITY,
	layers = {
		{y=9, rows={"       ","       ","...r...","       ","       ","       ","       "}},
		{y=8, rows={"       ","       ","...R...","       ","       ","       ","       "}},
		{y=7, rows={"       ","       ","...R...","       ","       ","       ","       "}},
		{y=6, rows={"       ","       ","...R...","       ","       ","       ","       "}},
		{y=5, rows={"       ","       ","...R...","       ","       ","       ","       "}},
		{y=4, rows={"PPPPPPP","PPPPPPP","PPPPPPP","PPPRPPP","PPPPPPP","PPPPPPP","PPPPPPP"}},
		{y=3, rows={"PPPPPPP","P     P","P     P","r     r","P     P","P     P","PPPPPPP"}},
		{y=2, rows={"PPPPPPP","P     P","P     P","P  R  P","P     P","P     P","PPPPPPP"}},
		{y=1, rows={"PPPPPPP","P OCO P","P     P","P  R  P","P     P","P     P","PPPPPPP"}},
		{y=0, rows={"PPPPPPP","PPPPPPP","PPPPPPP","PPPPPPP","PPPPPPP","PPPPPPP","PPPPPPP"}},
	},
})

return blueprints
