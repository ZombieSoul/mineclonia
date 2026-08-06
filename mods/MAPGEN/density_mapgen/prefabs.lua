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
	})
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
		B = "mcl_core:hayblock",  -- yellow bed surrogate (hay = yellow tint)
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
		-- Y=3: upper walls
		{y=3, rows={
			"LCWCWCL",
			".......",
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
-- Small surface structures (can be migrated from mapgen.lua later)
----------------------------------------------------------------------

-- Desert well: sandstone with water
blueprints.register("desert_well", {
	palette = {
		S = "mcl_core:sandstone",
		W = "mcl_core:water_source",
		[" "] = "air",
		["."] = nil,
	},
	layers = {
		{y=4, rows={"SSS","SSS","SSS"}},
		{y=3, rows={"S.S","S.S","S.S"}},
		{y=2, rows={"S.S","S.S","S.S"}},
		{y=1, rows={"SWS","W W","SW S"}},
		{y=0, rows={"SSS","SWS","SSS"}},
	},
})

-- Igloo: snow block dome
blueprints.register("igloo", {
	palette = {
		S = "mcl_core:snowblock",
		I = "mcl_core:ice",
		[" "] = "air",
		["."] = nil,
	},
	layers = {
		{y=3, rows={".SSS.","SSSSS"}},
		{y=2, rows={"SSSSS","S...S","SSSSS"}},
		{y=1, rows={"SSSSS","S...S","SS SS"}},
		{y=0, rows={"SSSSS","SSSSS","SSSSS"}},
	},
})

-- Swamp hut: spruce on stilts
blueprints.register("swamp_hut", {
	palette = {
		W = "mcl_trees:tree_spruce",
		P = "mcl_trees:wood_spruce",
		G = "mcl_panes:pane_natural",
		[" "] = "air",
		["."] = nil,
	},
	layers = {
		{y=4, rows={"PPPPP","PPPPP","PPPPP"}},
		{y=3, rows={"PGGPG","P...P","PGGPG"}},
		{y=2, rows={"PGGPG","P...P","PG  GP"}},
		{y=1, rows={"PPPPP","PPPPP","PPPPP"}},
	},
})

return blueprints
