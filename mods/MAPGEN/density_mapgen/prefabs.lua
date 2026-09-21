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
	B = "mcl_beds:bed_white_bottom", -- bed (bottom)
	D = "mcl_beds:bed_white_top",    -- bed (top) (white)
	H = "mcl_farming:hay_block",     -- hay bale
	X = "mcl_chests:chest",          -- chest
	G = "mcl_furnaces:furnace",      -- furnace
	M = "mcl_smoker:smoker",         -- smoker
	K = "mcl_grindstone:grindstone", -- grindstone
	R = "mcl_books:bookshelf",       -- bookshelf
	E = "mcl_lectern:lectern",       -- lectern
	N = "mcl_core:stone_smooth",     -- smooth stone (counter)
	O = "mcl_core:stonebrick",       -- stone bricks
	Q = "mcl_walls:cobble",          -- cobblestone wall (chimney cap)
	[" "] = "air",
	["."] = nil,                     -- skip (don't touch existing blocks)
}

----------------------------------------------------------------------
-- Shared palettes
----------------------------------------------------------------------

-- Plains village palette (MC plains_village palette, mapped to
-- mineclonia nodes). GENERATED building definitions below were converted
-- from the real Minecraft structure .nbt files (1.21.4,
-- data/minecraft/structure/village/plains/...), so every stair facing,
-- bed direction, chest/furnace front and wall torch matches MC exactly.
--
-- Engine facedir truth (core.dir_to_facedir): 0=south(+Z), 1=east(+X),
-- 2=north(-Z), 3=west(-X); 20+n = upside-down stair facing n.
-- wallmounted: 2=+X, 3=-X, 4=+Z, 5=-Z, 0=up.
--
-- Table palette entries are DIRECTIONAL: their param2 is written and
-- rotates with the blueprint. String entries never touch param2.
local VILLAGE = {
	C = "mcl_core:cobble",          -- cobblestone
	P = "mcl_trees:wood_oak",       -- oak planks
	L = "mcl_trees:tree_oak",       -- oak log (vertical grain)
	W = "mcl_panes:pane_natural",   -- glass pane
	T = "mcl_torches:torch",        -- floor torch (wallmounted up)
	R = "mcl_books:bookshelf",      -- bookshelf
	N = "mcl_core:stone_smooth",    -- smooth stone
	Q = "mcl_walls:cobble",         -- cobblestone wall
	H = "mcl_farming:hay_block",    -- hay bale
	F = "mcl_fences:oak_fence",     -- oak fence
	["~"] = "mcl_core:water_source",-- water (fountain basin)
	p = "mcl_core:grass_path",      -- dirt path (MC dirt_path)
	O = "mcl_core:stonebrick",      -- stone bricks
	[" "] = "air",
	["."] = nil,                    -- skip (don't touch existing blocks)
}

-- Merge per-building directional overrides over the shared palette.
local function mpal(over)
	local t = {}
	for k, v in pairs(VILLAGE) do t[k] = v end
	for k, v in pairs(over) do t[k] = v end
	return t
end

----------------------------------------------------------------------
-- Village Buildings -- CONVERTED FROM MC 1.21.4 plains .nbt (see manifest).

blueprints.register("village/small_house_1", {
	palette = mpal({["A"] = "mcl_trees:stripped_oak", ["B"] = {name="mcl_beds:bed_white_bottom", p2=1}, ["D"] = {name="mcl_beds:bed_white_top", p2=1}, ["I"] = {name="mcl_stairs:stair_oak", p2=1}, ["J"] = {name="mcl_torches:torch_wall", p2=3, rot="wallmounted"}, ["O"] = {name="mcl_stairs:stair_oak", p2=0}, ["S"] = {name="mcl_stairs:stair_oak", p2=3}, ["U"] = {name="mcl_stairs:stair_oak", p2=2}}),
	layers = {
		{y=0, rows={
			".......",
			".ACCCA.",
			".CPPPC.",
			".CP.PC.",
			".CPPPC.",
			".ACCCA.",
			".......",
		}},
		{y=1, rows={
			".......",
			".ACCCA.",
			".C BDC.",
			".    C.",
			".C  IC.",
			".ACCCA.",
			".......",
		}},
		{y=2, rows={
			".......",
			".ACWCA.",
			"JC   C.",
			".    W.",
			"JC   C.",
			".ACWCA.",
			".......",
		}},
		{y=3, rows={
			".......",
			".ACCCA.",
			".C   C.",
			".C  JC.",
			".C   C.",
			".ACCCA.",
			".......",
		}},
		{y=4, rows={
			"OOOOOOS",
			"IPPPPPS",
			"IP   PS",
			"IP   PS",
			"IP   PS",
			"IPPPPPS",
			"IUUUUUU",
		}},
		{y=5, rows={
			".......",
			".IOOOO.",
			".IPPPS.",
			".IP PS.",
			".IPPPS.",
			".IUUUU.",
			".......",
		}},
		{y=6, rows={
			".......",
			".......",
			"..IOO..",
			"..IPS..",
			"..IUS..",
			".......",
			".......",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/small_house_2", {
	palette = mpal({["A"] = "mcl_trees:stripped_oak", ["B"] = "mcl_colorblocks:hardened_clay_white", ["D"] = {name="mcl_stairs:stair_oak", p2=3}, ["I"] = {name="mcl_stairs:stair_oak", p2=1}, ["J"] = {name="mcl_beds:bed_yellow_bottom", p2=1}, ["O"] = {name="mcl_beds:bed_yellow_top", p2=1}, ["S"] = {name="mcl_torches:torch_wall", p2=3, rot="wallmounted"}}),
	layers = {
		{y=0, rows={
			".......",
			".ACCCA.",
			".CPPPC.",
			".CP.PC.",
			".CPPPC.",
			".ACCCA.",
			".......",
		}},
		{y=1, rows={
			".......",
			".ABBBA.",
			".BDPIB.",
			".    B.",
			".B JOB.",
			".ABBBA.",
			".......",
		}},
		{y=2, rows={
			".......",
			".ABWBA.",
			".B   B.",
			".    W.",
			".B   B.",
			".ABWBA.",
			".......",
		}},
		{y=3, rows={
			".......",
			".ABBBA.",
			".B   B.",
			"SB  SB.",
			".B   B.",
			".ABBBA.",
			".......",
		}},
		{y=4, rows={
			"PPPPPPP",
			"PPPPPPP",
			"PP   PP",
			"PP   PP",
			"PP   PP",
			"PPPPPPP",
			"PPPPPPP",
		}},
		{y=5, rows={
			".......",
			".PPPPP.",
			".PPPPP.",
			".PP PP.",
			".PPPPP.",
			".PPPPP.",
			".......",
		}},
		{y=6, rows={
			".......",
			".......",
			"..PPP..",
			"..PPP..",
			"..PPP..",
			".......",
			".......",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/medium_house", {
	palette = mpal({["A"] = "mcl_core:dirt", ["B"] = "mcl_core:dirt_with_grass", ["D"] = "mcl_trees:stripped_oak", ["I"] = {name="mcl_stairs:stair_oak", p2=1}, ["J"] = {name="mcl_stairs:stair_oak", p2=2}, ["O"] = {name="mcl_beds:bed_white_bottom", p2=1}, ["S"] = {name="mcl_beds:bed_white_top", p2=1}, ["U"] = {name="mcl_stairs:stair_oak", p2=0}, ["V"] = "mcl_trees:tree_oak", ["Y"] = {name="mcl_torches:torch_wall", p2=3, rot="wallmounted"}, ["Z"] = {name="mcl_torches:torch_wall", p2=2, rot="wallmounted"}, a = {name="mcl_stairs:stair_oak", p2=3}, b = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}}),
	layers = {
		{y=0, rows={
			".............",
			".AAAAAA......",
			".AAAAAA......",
			"BAAAAAAAAAAA.",
			"AAAAAAAAAAAA.",
			".AAAAAAAAAAA.",
			".AAAAAAAAAAA.",
			".AAAAAAAAAAA.",
			".AAAAAAAAAAA.",
			".AAAAAAAAAAA.",
			".............",
		}},
		{y=1, rows={
			".............",
			".DCCCCD......",
			".CPPPPC......",
			"ICPPPPCCCCCD.",
			".CPPPPPPPPPC.",
			".CPPPPPPPPPC.",
			".CPPPP.PPPPC.",
			".CPP.PPPPPPC.",
			".CPPPPPPPPPC.",
			".DCCCCCCCCCD.",
			".............",
		}},
		{y=2, rows={
			".............",
			".DCCCCD......",
			".C    C......",
			".     CCCCCD.",
			".C        FC.",
			".CJ      OSC.",
			".CF        C.",
			".CU      OSC.",
			".C    F   FC.",
			".DCCCCCCCCCD.",
			".............",
		}},
		{y=3, rows={
			".............",
			".DVWWVD......",
			"YD    P......",
			".     PVWWVD.",
			"YD        .C.",
			".V         C.",
			".W.       YCZ",
			".V         C.",
			".D    .   .C.",
			".DVWWVDVWWVD.",
			".............",
		}},
		{y=4, rows={
			"IP....Pa.....",
			"IDCCCCDa.....",
			"IP    PPUUUUU",
			"IPZ   PCCCCDP",
			"IP         C.",
			"IP         C.",
			"IP         C.",
			"IP         C.",
			"IP    b    C.",
			"IDCCCCCCCCCDP",
			"IP....PaJJJJJ",
		}},
		{y=5, rows={
			".IP..Pa......",
			".IPCCPa......",
			".IP  Pa......",
			".IP  PPUUUUUU",
			".IP  PPPPPPPP",
			".IP        V.",
			".IP        W.",
			".IP        V.",
			".IPPPPPPPPPPP",
			".IPCCPJJJJJJJ",
			".IP..Pa......",
		}},
		{y=6, rows={
			"..IPPa.......",
			"..IPPa.......",
			"..IPPa.......",
			"..IPPa.......",
			"..IPPPUUUUUUU",
			"..IPPPPPPPPPP",
			"..IPP      C.",
			"..IPPPPPPPPPP",
			"..IPPPJJJJJJJ",
			"..IPPa.......",
			"..IPPa.......",
		}},
		{y=7, rows={
			"...Ia........",
			"...Ia........",
			"...Ia........",
			"...Ia........",
			"...Ia........",
			"...IPUUUUUUUU",
			"...IPPPPPPPPP",
			"...IPJJJJJJJJ",
			"...Ia........",
			"...Ia........",
			"...Ia........",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/butcher_shop", {
	palette = mpal({["A"] = "mcl_trees:tree_oak", ["B"] = "mcl_stairs:slab_stone", ["D"] = {name="mcl_stairs:stair_oak", p2=1}, ["I"] = "mcl_core:dirt_with_grass", ["J"] = "mcl_core:dirt", ["M"] = {name="mcl_smoker:smoker", p2=3}, ["O"] = {name="mcl_stairs:stair_oak", p2=3}, ["S"] = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}, ["U"] = {name="mcl_torches:torch_wall", p2=3, rot="wallmounted"}, ["V"] = "mcl_flowerpots:flower_pot_dandelion", ["Y"] = {name="mcl_stairs:stair_oak", p2=0}, ["Z"] = {name="mcl_stairs:stair_oak", p2=22}, a = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}, b = {name="mcl_stairs:stair_oak", p2=20}, c = {name="mcl_stairs:stair_oak", p2=2}}),
	layers = {
		{y=0, rows={
			"...........",
			".ACCCACCCA.",
			".CPPPPBBBC.",
			".CPPPPBBBC.",
			"DCPPPPBBBC.",
			".CPPPPPPPC.",
			".ACCCCCCCA.",
			"...AIJJCIA.",
			"...AIIIIIA.",
			"...AII.IIA.",
			"...AIIIIIA.",
			"...AAAAAAA.",
		}},
		{y=1, rows={
			"...........",
			".ACCCACCCA.",
			".COFD  B C.",
			".      B C.",
			".        C.",
			".CP     MC.",
			".ACCCCC CA.",
			"...F.HH..F.",
			"...F.....F.",
			"...F.....F.",
			"...F.....F.",
			"...FFFFFFF.",
		}},
		{y=2, rows={
			".....S.....",
			".AAWAAAWAA.",
			"UA .     A.",
			".        W.",
			".        W.",
			"UAV     QA.",
			".AAWWAA CA.",
			"...........",
			"...........",
			"...........",
			"...........",
			"...T.....T.",
		}},
		{y=3, rows={
			"YYYYYYYYYYY",
			"ZAPPPPPPPAZ",
			".C a     C.",
			".C       C.",
			".C       C.",
			".C     SQC.",
			"bAPPPPPPPAb",
			"ccccccccccc",
			"...........",
			"...........",
			"...........",
			"...........",
		}},
		{y=4, rows={
			"...........",
			"YYYYYYYYYYY",
			"ZCPPPPPPPCZ",
			".C       C.",
			".C       C.",
			"bCPPPPPPQCb",
			"ccccccccccc",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
		}},
		{y=5, rows={
			"...........",
			"...........",
			"YYYYYYYYYYY",
			"ZCPPPPPPPCZ",
			"bCPPPPPPPCb",
			"ccccccccCcc",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
		}},
		{y=6, rows={
			"...........",
			"...........",
			"...........",
			"YYYYYYYYYYY",
			"ccccccccccc",
			"........Q..",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
		}},
		{y=7, rows={
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"........Q..",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/library", {
	palette = mpal({["A"] = "mcl_trees:tree_oak", ["B"] = {name="mcl_stairs:stair_oak", p2=2}, ["D"] = {name="mcl_stairs:stair_cobble", p2=0}, ["E"] = {name="mcl_lectern:lectern", p2=2}, ["I"] = {name="mcl_stairs:stair_oak", p2=1}, ["J"] = {name="mcl_stairs:stair_cobble", p2=2}, ["O"] = {name="mcl_stairs:stair_oak", p2=0}, ["S"] = {name="mcl_torches:torch_wall", p2=3, rot="wallmounted"}, ["U"] = {name="mcl_torches:torch_wall", p2=2, rot="wallmounted"}, ["V"] = {name="mcl_stairs:stair_oak", p2=3}, ["Y"] = {name="mcl_stairs:stair_oak", p2=23}, ["Z"] = {name="mcl_stairs:stair_oak", p2=21}, a = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}, b = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}, c = {name="mcl_stairs:stair_oak", p2=22}, d = {name="mcl_stairs:stair_oak", p2=20}}),
	layers = {
		{y=0, rows={
			"...........",
			"...ACCCCCA.",
			"...CCCCCCC.",
			"...CCCCCCC.",
			"...CCCCCCC.",
			"...ACCCCCC.",
			"..CCCCCCCC.",
			".CCCCCCCCC.",
			".CCCCCCCCC.",
			".CCCCCCCCC.",
			"..CCCCCCCC.",
			"...ACCCCCC.",
			"...CCCCCCC.",
			"...CCCCCCC.",
			"...CCCCCCC.",
			"...ACCCCCA.",
			"...........",
		}},
		{y=1, rows={
			"...........",
			"...APPPPPA.",
			"...P   BBP.",
			"...P D  IP.",
			"...P C  IP.",
			"...A C  RP.",
			"..C  E  RP.",
			".C      RP.",
			".        P.",
			".C      RP.",
			"..C  E  RP.",
			"...A C  RP.",
			"...P C  IP.",
			"...P J  IP.",
			"...P   OOP.",
			"...APPPPPA.",
			"...........",
		}},
		{y=2, rows={
			"...........",
			"..SAPAWAPA.",
			"...P     P.",
			"...W     A.",
			"...P D   W.",
			"...A C   A.",
			"..C     RPU",
			"SC       A.",
			".        W.",
			"SC       A.",
			"..C     RPU",
			"...A C   A.",
			"...P J   W.",
			"...W     A.",
			"...P     P.",
			"..SAPAWAPA.",
			"...........",
		}},
		{y=3, rows={
			"...........",
			"...APPPPPA.",
			"...P     P.",
			"...P     P.",
			"...P     P.",
			"...A D   P.",
			"..CPPPU  P.",
			".CPPPP   P.",
			".CPPPP   P.",
			".CPPPP   P.",
			"..CPPPU  P.",
			"...A J   P.",
			"...P     P.",
			"...P     P.",
			"...P     P.",
			"...APPPPPA.",
			"...........",
		}},
		{y=4, rows={
			"...........",
			"...AAAAAAA.",
			"...A     A.",
			"...A     A.",
			"...A     A.",
			"...A     A.",
			"..FP     A.",
			".F.      A.",
			".F.PV    A.",
			".F.      A.",
			"..FP     A.",
			"...A     A.",
			"...A     A.",
			"...A     A.",
			"...A     A.",
			"...AAAAAAA.",
			"...........",
		}},
		{y=5, rows={
			"..IY.....ZV",
			"..IAPPPPPAV",
			"..IP     PV",
			"..IP     PV",
			"..IP     PV",
			"...A     PV",
			"...P     PV",
			"...      PV",
			"...P     PV",
			"...      PV",
			"...P     PV",
			"...A     PV",
			"..IP     PV",
			"..IP     PV",
			"..IP     PV",
			"..IAPPPPPAV",
			"..IY.....ZV",
		}},
		{y=6, rows={
			"...IY...ZV.",
			"...IPPPPPV.",
			"...IP a PV.",
			"...IP   PV.",
			"...IP   PV.",
			"...AP   PV.",
			"...P    PV.",
			"...P    PV.",
			"...P    PV.",
			"...P    PV.",
			"...P    PV.",
			"...AP   PV.",
			"...IP   PV.",
			"...IP   PV.",
			"...IP b PV.",
			"...IPPPPPV.",
			"...IY...ZV.",
		}},
		{y=7, rows={
			"....IY.ZV..",
			"....IAAAV..",
			"....IP PV..",
			"....IP PV..",
			"....IP PV..",
			"..OOOP PV..",
			"..cAPP PV..",
			"...A   PV..",
			"...A   PV..",
			"...A   PV..",
			"..dAPP PV..",
			"..BBIP PV..",
			"....IP PV..",
			"....IP PV..",
			"....IP PV..",
			"....IAAAV..",
			"....IY.ZV..",
		}},
		{y=8, rows={
			".....IPV...",
			".....IPV...",
			".....IPV...",
			".....IPV...",
			".....IPV...",
			".....IPV...",
			"..OOOOPV...",
			"..cPPPPV...",
			"...P  PV...",
			"..dPPPPV...",
			"..BBBBPV...",
			".....IPV...",
			".....IPV...",
			".....IPV...",
			".....IPV...",
			".....IPV...",
			".....IPV...",
		}},
		{y=9, rows={
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"..OOOOV....",
			"..PPPPV....",
			"..BBBBV....",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/weaponsmith", {
	palette = mpal({["A"] = {name="mcl_stairs:stair_cobble", p2=1}, ["B"] = "mcl_trees:tree_oak", ["D"] = {name="mcl_stairs:stair_oak", p2=1}, ["G"] = {name="mcl_furnaces:furnace", p2=3}, ["I"] = {name="mcl_stairs:stair_oak", p2=0}, ["J"] = "mcl_panes:bar", ["K"] = {name="mcl_grindstone:grindstone", p2=1}, ["O"] = {name="mcl_torches:torch_wall", p2=2, rot="wallmounted"}, ["S"] = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}, ["U"] = {name="mcl_torches:torch_wall", p2=3, rot="wallmounted"}, ["V"] = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}, ["X"] = {name="mcl_chests:chest", p2=0}, ["Y"] = "mcl_stairs:slab_stone", ["Z"] = {name="mcl_stairs:stair_oak", p2=22}, a = {name="mcl_stairs:stair_oak", p2=20}, b = {name="mcl_stairs:stair_oak", p2=2}}),
	layers = {
		{y=0, rows={
			".CCCCCCC.",
			"ACCCCCCC.",
			"ACCCCCCC.",
			".CCCCCCC.",
			".CCCCCCC.",
			".CCCCCCC.",
			".BCCCCCB.",
			".CCCCCCC.",
			".CCCCCCC.",
			".BCCCCCB.",
			".........",
		}},
		{y=1, rows={
			".F...CCC.",
			"..K..CCC.",
			".....CCC.",
			"....CCCC.",
			".F..C XC.",
			"....B  C.",
			".B P   B.",
			".P   FDP.",
			".P   IPP.",
			".BPPPPPB.",
			".........",
		}},
		{y=2, rows={
			".F...JJC.",
			".......CO",
			".......C.",
			"....GCCB.",
			".F..C  W.",
			"...SB  B.",
			".B P   B.",
			".P   . P.",
			".P    UP.",
			".BPWPWPB.",
			"....V....",
		}},
		{y=3, rows={
			".F...CCC.",
			".....CCC.",
			".....CCC.",
			"....GCCC.",
			".F..C  C.",
			"....B  C.",
			".BPP   B.",
			".P     P.",
			".P     P.",
			".BPPPPPB.",
			".........",
		}},
		{y=4, rows={
			".CCCCCCC.",
			".CCCCCCC.",
			".CCCCCCC.",
			".CCCCCCC.",
			".CCCCCCC.",
			".CCCCCCC.",
			".BCCCCCB.",
			".BCCCCCB.",
			".BCCCCCB.",
			".BBBBBBB.",
			".........",
		}},
		{y=5, rows={
			".YYYYYYY.",
			".Y....CY.",
			".Y....CY.",
			".Y..T..Y.",
			".Y.....Y.",
			"IIIIIIIII",
			"ZB     BZ",
			".P     P.",
			".P     P.",
			"aBPPPPPBa",
			"bbbbbbbbb",
		}},
		{y=6, rows={
			".........",
			"......Q..",
			".........",
			".........",
			".........",
			".........",
			"IIIIIIIII",
			"ZP     PZ",
			"aP     Pa",
			"bbbbbbbbb",
			".........",
		}},
		{y=7, rows={
			".........",
			".........",
			".........",
			".........",
			".........",
			".........",
			".........",
			"IIIIIIIII",
			"bbbbbbbbb",
			".........",
			".........",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/well", {
	palette = mpal({["A"] = {name="mcl_bells:bell", p2=0}}),
	layers = {
		{y=0, rows={
			".ppppppp.",
			"pp.pppppp",
			"p.CCCCC.p",
			"ppCCCCCpp",
			"ppCCCCCpp",
			"ppCCCCCpp",
			".pCCCCCpp",
			"pp.pppp.p",
			".ppppppp.",
		}},
		{y=1, rows={
			".........",
			".........",
			"..TCCCT..",
			"..C~~~C..",
			"..C~C~C..",
			"..C~~~C..",
			"..TCCCT..",
			".........",
			".........",
		}},
		{y=2, rows={
			".........",
			".........",
			"....A....",
			"....~....",
			"...~C~...",
			"....~....",
			".........",
			".........",
			".........",
		}},
		{y=3, rows={
			".........",
			".........",
			".........",
			"....~....",
			"...~~~...",
			"....~....",
			".........",
			".........",
			".........",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/lamp_post", {
	palette = mpal({["A"] = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}, ["B"] = {name="mcl_torches:torch_wall", p2=3, rot="wallmounted"}, ["D"] = "mcl_trees:bark_stripped_oak", ["I"] = {name="mcl_torches:torch_wall", p2=2, rot="wallmounted"}, ["J"] = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}}),
	layers = {
		{y=0, rows={
			"...",
			"...",
			"...",
		}},
		{y=1, rows={
			"...",
			".F.",
			"...",
		}},
		{y=2, rows={
			"...",
			".F.",
			"...",
		}},
		{y=3, rows={
			".A.",
			"BDI",
			".J.",
		}},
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
