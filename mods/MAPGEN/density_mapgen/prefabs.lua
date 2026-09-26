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
-- Village Buildings -- CONVERTED FROM Mineclonia's mcl_villages
-- schematics (upstream mods/MAPGEN/mcl_villages/schematics/new_villages,
-- WTFPL / CC content authored for this game; NO Mojang assets).

blueprints.register("village/small_house_1", {
	palette = mpal({["A"] = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}, ["B"] = {name="mcl_stairs:slab_oak", p2=0}, ["D"] = {name="mcl_stairs:slab_oak_top", p2=0}, ["I"] = {name="mcl_stairs:stair_oak", p2=20}, ["J"] = {name="mcl_beds:bed_red_top", p2=3}, ["O"] = {name="mcl_beds:bed_red_bottom", p2=3}, ["S"] = "mcl_flowerpots:flower_pot_oxeye_daisy", ["U"] = {name="mcl_stairs:slab_cobble", p2=0}, ["V"] = "mcl_core:stonebrickcarved", ["Y"] = "mcl_core:glass", ["Z"] = {name="mcl_stairs:stair_cobble", p2=1}, a = {name="mcl_stairs:stair_cobble", p2=3}, b = {name="mcl_doors:door_oak_b_1", p2=0}, c = {name="mcl_doors:door_oak_t_1", p2=0}, d = {name="mcl_stairs:stair_cobble_outer", p2=2}, f = {name="mcl_stairs:stair_cobble", p2=2}, h = {name="mcl_stairs:stair_cobble_outer", p2=3}, i = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}, j = {name="mcl_stairs:stair_oak", p2=2}}),
	layers = {
		{y=0, rows={
			".........",
			".........",
			".........",
			"....A....",
			"..BDIDB..",
			".........",
			".........",
			"..CCCCC..",
		}},
		{y=1, rows={
			"..LPPPL..",
			"..LPPPL..",
			"..LPPPL..",
			".BPCTCPB.",
			"...PCP...",
			"....B....",
			"..CCCCC..",
			"..PJODP..",
		}},
		{y=2, rows={
			"..P..SP..",
			"..P...P..",
			".BC...CB.",
			"...C.C...",
			"....U....",
			"..CCVCC..",
			"..P...P..",
			"..Y...Y..",
		}},
		{y=3, rows={
			"..P...P..",
			".BP...PB.",
			"...P.P...",
			"....B....",
			"..CCCCC..",
			"..P...P..",
			"..P...P..",
			"..P...P..",
		}},
		{y=4, rows={
			".BC...CB.",
			"...C.C...",
			"....U....",
			".ZCCCCCa.",
			"..LPbPL..",
			"..LYcYL..",
			"..LPPPL..",
			".BPCTCPB.",
		}},
		{y=5, rows={
			"...PCP...",
			"....B....",
			".dfffffh.",
			".........",
			".........",
			"..i...i..",
			"..BBjBB..",
			".........",
		}},
		{y=6, rows={
			".........",
			".........",
			".........",
			".........",
			".........",
			".........",
			".........",
			".........",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/small_house_2", {
	palette = mpal({["A"] = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}, ["B"] = {name="mcl_stairs:slab_oak_top", p2=0}, ["D"] = {name="mcl_beds:bed_red_top", p2=3}, ["I"] = {name="mcl_beds:bed_red_bottom", p2=3}, ["J"] = {name="mcl_beds:bed_pink_bottom", p2=1}, ["O"] = {name="mcl_beds:bed_pink_top", p2=1}, ["S"] = {name="mcl_stairs:slab_stone_top", p2=0}, ["U"] = "mcl_flowerpots:flower_pot_blue_orchid", ["V"] = "mcl_core:stonebrickcarved", ["Y"] = "mcl_core:glass", ["Z"] = "mcl_walls:cobble_12", a = "mcl_walls:cobble_6", b = {name="mcl_stairs:stair_cobble", p2=1}, c = {name="mcl_stairs:stair_cobble", p2=3}, d = {name="mcl_doors:door_oak_b_2", p2=2}, f = {name="mcl_doors:door_oak_t_2", p2=2}, h = {name="mcl_stairs:stair_cobble_outer", p2=2}, i = {name="mcl_stairs:stair_cobble", p2=2}, j = {name="mcl_stairs:stair_cobble_outer", p2=3}, k = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}}),
	layers = {
		{y=0, rows={
			"...........",
			"...........",
			"...........",
			".....A.....",
			".BBBBBBBBB.",
			"...........",
			"...........",
			"..CCCCCCC..",
		}},
		{y=1, rows={
			"..LPPPPPL..",
			"..LPPPPPL..",
			"..LPPPPPL..",
			".BCCCCCCCB.",
			"..LPPPPPL..",
			"...........",
			"..CCCCCCC..",
			"..LDI.JOL..",
		}},
		{y=2, rows={
			"..L..S..L..",
			"..L..U..L..",
			".BC.....CB.",
			"..P.....P..",
			"...LPPPL...",
			"..CCCVCCC..",
			"..L.....L..",
			"..Y.....Y..",
		}},
		{y=3, rows={
			"..Y.....Y..",
			".BC.....CB.",
			"..P.....P..",
			"...PLLLP...",
			"..CCCCCCC..",
			"..LB...BL..",
			"..LU...UL..",
			"..L.....L..",
		}},
		{y=4, rows={
			".BCZ...aCB.",
			"..PT...TP..",
			"...LPPPL...",
			".bCCCCCCCc.",
			"..LCCdCCL..",
			"..LCYfYCL..",
			"..LCPPPCL..",
			".BCLLCLLCB.",
		}},
		{y=5, rows={
			"..LPPPPPL..",
			"...........",
			".hiiiiiiij.",
			"...........",
			"...........",
			"..k.....k..",
			".BBBBBBBBB.",
			"...........",
		}},
		{y=6, rows={
			"...........",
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

blueprints.register("village/medium_house", {
	palette = mpal({["0"] = {name="mcl_stairs:stair_andesite_smooth", p2=2}, ["1"] = {name="mcl_stairs:stair_andesite_smooth_outer", p2=2}, ["2"] = {name="mcl_stairs:stair_andesite_smooth_outer", p2=3}, ["A"] = "mcl_core:glass", ["B"] = "mcl_core:andesite_smooth", ["D"] = "mcl_core:stonebrick", ["I"] = {name="mcl_stairs:stair_oak", p2=3}, ["J"] = "mcl_crafting_table:crafting_table", ["O"] = {name="mcl_torches:torch_wall", p2=2, rot="wallmounted"}, ["S"] = {name="mcl_stairs:slab_oak_top", p2=0}, ["U"] = {name="mcl_beds:bed_brown_top", p2=2}, ["V"] = {name="mcl_stairs:stair_oak_outer", p2=1}, ["Y"] = {name="mcl_stairs:stair_oak", p2=0}, ["Z"] = {name="mcl_stairs:stair_oak_outer", p2=0}, a = {name="mcl_stairs:stair_oak", p2=1}, b = {name="mcl_beds:bed_brown_bottom", p2=2}, c = {name="mcl_chests:chest_small", p2=1}, d = {name="mcl_torches:torch_wall", p2=3, rot="wallmounted"}, f = "mcl_lanterns:lantern_floor", h = {name="mcl_beds:bed_red_top", p2=3}, i = {name="mcl_beds:bed_red_bottom", p2=3}, j = {name="mcl_stairs:stair_oak_outer", p2=2}, k = {name="mcl_stairs:stair_oak", p2=2}, l = {name="mcl_stairs:stair_oak_outer", p2=3}, m = "mcl_core:stonebrickcarved", n = "mcl_armor_stand:armor_stand", o = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}, q = {name="mcl_beds:bed_white_top", p2=3}, r = {name="mcl_beds:bed_white_bottom", p2=3}, s = {name="mcl_beds:bed_lime_bottom", p2=1}, t = {name="mcl_beds:bed_lime_top", p2=1}, u = {name="mcl_doors:door_oak_b_1", p2=0}, w = {name="mcl_doors:door_oak_t_1", p2=0}, x = {name="mcl_stairs:stair_andesite_smooth", p2=1}, y = {name="mcl_stairs:stair_andesite_smooth", p2=3}, z = "mcl_lanterns:lantern_ceiling"}),
	layers = {
		{y=0, rows={
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"..CCCCCCC..",
			"..PCCCCCP..",
			"..PCAAACP..",
		}},
		{y=1, rows={
			"..PCBBBCP..",
			"..PCCCCCP..",
			"..PCAAACP..",
			"..PCBBBCP..",
			"..P.....P..",
			"..T.....T..",
			"...........",
			"..CCCCCCC..",
			"..CDI..JC..",
			"..CI...OC..",
			"..C...SSC..",
			"..C....UC..",
			"..C.....C..",
		}},
		{y=2, rows={
			"..C.....C..",
			"...CCCCC...",
			"...VYYYZ...",
			"...........",
			"..CCCCCCC..",
			"..CDD...C..",
			"..CSD...C..",
			"..C.aSSSC..",
			"..C....bC..",
			"..C.....C..",
			"..C.....C..",
			"...C...C...",
			"...aAAAI...",
		}},
		{y=3, rows={
			"...........",
			"..CCCCCCC..",
			"..CDD..cC..",
			"..CDD...C..",
			"..CPPSSSC..",
			"..C.....C..",
			"..C.....C..",
			"..Cd...OC..",
			"...CCCCC...",
			"...aPPPI...",
			"....VYZ....",
			"..CPPPPPC..",
			"..CR....C..",
		}},
		{y=4, rows={
			"..Af....A..",
			"..BSSSSSB..",
			"..Chi...C..",
			"..A.....A..",
			"..B.....B..",
			"...CCCCC...",
			"...aPPPI...",
			"....jkl....",
			"..CPPmPPC..",
			"..C....kC..",
			"..A.....A..",
			"..BSSSSSB..",
			"..C.....C..",
		}},
		{y=5, rows={
			"..A.....A..",
			"..B.....B..",
			"...C...C...",
			"...aAAAI...",
			"...........",
			"..CPPPPPC..",
			"..C.....C..",
			"..A.....A..",
			"..BSSSSSB..",
			"..C.....C..",
			"..A.....A..",
			"..B.....B..",
			"...C...C...",
		}},
		{y=6, rows={
			"...aAAAI...",
			"...........",
			"..CPPPPPC..",
			"..Cn...YC..",
			"..C....oC..",
			"..CSSSSSC..",
			"..Cqr.stC..",
			"..C.....C..",
			"..C.....C..",
			"...CCCCC...",
			"...jkkkl...",
			"...........",
			"..CCCBCCC..",
		}},
		{y=7, rows={
			"..PCCuCCP..",
			"..PCAwACP..",
			"..PBBBBBP..",
			"..PCCCCCP..",
			"..PCAAACP..",
			"..PBBBBBP..",
			"..P.....P..",
			"..T.....T..",
			"...........",
			"..xBBBBBy..",
			"...........",
			"...........",
			"..z.....z..",
		}},
		{y=8, rows={
			"..0000000..",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"..1000002..",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
		}},
		{y=9, rows={
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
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

blueprints.register("village/butcher_shop", {
	palette = mpal({["A"] = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}, ["B"] = "mcl_fences:oak_fence_gate", ["D"] = "mcl_panes:pane_natural_flat", ["I"] = "mcl_panes:bar_flat", ["J"] = {name="mcl_stairs:stair_oak_outer", p2=1}, ["O"] = {name="mcl_stairs:stair_oak", p2=0}, ["S"] = {name="mcl_stairs:stair_oak_outer", p2=0}, ["U"] = {name="mcl_stairs:stair_oak", p2=20}, ["V"] = {name="mcl_smoker:smoker", p2=1}, ["Y"] = "mcl_pressureplates:pressure_plate_oak_off", ["Z"] = "mcl_itemframes:frame", a = {name="mcl_stairs:slab_stone", p2=0}, b = {name="mcl_stairs:stair_oak", p2=1}, c = {name="mcl_stairs:stair_oak", p2=3}, d = {name="mcl_stairs:stair_oak", p2=23}, f = {name="mcl_stairs:stair_oak", p2=21}, h = "mcl_core:stonebrickcarved", i = "mcl_core:ladder", j = {name="mcl_doors:door_oak_b_1", p2=2}, k = {name="mcl_doors:door_oak_t_1", p2=2}, l = {name="mcl_stairs:stair_oak_outer", p2=2}, m = {name="mcl_stairs:stair_oak", p2=2}, n = {name="mcl_stairs:stair_oak_outer", p2=3}, o = {name="mcl_stairs:stair_oak", p2=22}, q = {name="mcl_stairs:stair_cobble", p2=1}, r = {name="mcl_stairs:stair_cobble", p2=3}, s = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}, t = {name="mcl_doors:trapdoor_oak_open", p2=22}, u = {name="mcl_stairs:stair_cobble_outer", p2=2}, w = {name="mcl_stairs:stair_cobble", p2=2}, x = {name="mcl_stairs:stair_cobble_outer", p2=3}}),
	layers = {
		{y=0, rows={
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			".CCCCCC.",
			".FFFFFF.",
			".T....T.",
			"........",
			"........",
		}},
		{y=1, rows={
			"........",
			"........",
			"........",
			"........",
			".CggggC.",
			".F....F.",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			".CggggC.",
		}},
		{y=2, rows={
			".F....F.",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			".CggggC.",
			".F....F.",
			"........",
			"........",
			"........",
			"........",
		}},
		{y=3, rows={
			"........",
			"........",
			"........",
			".CggggC.",
			".F....F.",
			"........",
			".A....A.",
			"........",
			"........",
			"........",
			"........",
			"........",
			".CCCCCC.",
			".CBPPPC.",
		}},
		{y=4, rows={
			".C.PDDC.",
			".CPPPPC.",
			".LIIIIL.",
			".JOOOOS.",
			"..UUUU..",
			"........",
			"........",
			".CCCCCC.",
			".P..VFP.",
			".P...YP.",
			".P..Z.P.",
			".IaaaaI.",
			".b....c.",
			".d..Z.f.",
		}},
		{y=5, rows={
			"..CCCC..",
			"........",
			".CChCCC.",
			".P....P.",
			".D....D.",
			".P...ZP.",
			".IaaaaI.",
			".b....c.",
			".d....f.",
			"..CCCC..",
			"........",
			".CCCCCC.",
			".Pi.OOP.",
			".Pi...P.",
		}},
		{y=6, rows={
			".Pi.Z.P.",
			".IiaaaI.",
			".bi...c.",
			".d....f.",
			"..CCCC..",
			"........",
			".CCCCCC.",
			".CPjPPC.",
			".CPkPPC.",
			".CP.PPC.",
			".LIIIIL.",
			".lmmmmn.",
			"..oooo..",
			"........",
		}},
		{y=7, rows={
			"........",
			".qCCCr..",
			"........",
			".sZ.ZZs.",
			"...t....",
			"........",
			"........",
			"........",
			"........",
			"........",
			".uwwwx..",
			"........",
			"........",
			"........",
		}},
		{y=8, rows={
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
			"........",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/library", {
	palette = mpal({["A"] = "mcl_core:stonebrick", ["B"] = "mcl_core:glass", ["D"] = {name="mcl_stairs:slab_oak", p2=0}, ["I"] = {name="mcl_lectern:lectern", p2=2}, ["J"] = {name="mcl_stairs:slab_oak_top", p2=0}, ["O"] = "mcl_flowerpots:flower_pot_blue_orchid", ["S"] = "mcl_lanterns:lantern_ceiling", ["U"] = {name="mcl_stairs:stair_oak", p2=1}, ["V"] = "mcl_pressureplates:pressure_plate_oak_on", ["Y"] = "mcl_lanterns:lantern_floor", ["Z"] = {name="mcl_stairs:stair_oak", p2=22}, a = "mcl_flowerpots:flower_pot_tulip_white", b = "mcl_flowerpots:flower_pot_tulip_pink", c = {name="mcl_stairs:stair_oak", p2=23}, d = {name="mcl_stairs:stair_oak", p2=3}, f = "mcl_core:stonebrickcarved", h = "mcl_flowerpots:flower_pot_tulip_red", i = {name="mcl_doors:door_oak_b_1", p2=2}, j = {name="mcl_doors:door_oak_t_1", p2=2}, k = {name="mcl_stairs:stair_stonebrick", p2=1}, l = {name="mcl_stairs:stair_stonebrick", p2=3}, m = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}, n = {name="mcl_stairs:stair_stonebrick_outer", p2=2}, o = {name="mcl_stairs:stair_stonebrick", p2=2}, q = {name="mcl_stairs:stair_stonebrick_outer", p2=3}}),
	layers = {
		{y=0, rows={
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..CCCCCCCCCC..",
			"..APPPPPPPPA..",
			"..APPPPPPPPA..",
			"..ABBBBBBBBA..",
			"..ABBBBBBBBA..",
			"..PPPPPPPPPP..",
			"..TDDDDDDDDT..",
		}},
		{y=1, rows={
			"..CAAAAAAAAC..",
			"..PR.....IJP..",
			"..PR......OP..",
			"..B........B..",
			"..B...S....B..",
			"..P...P....P..",
			"..DBBBBBBBBD..",
			"..CAAACAAAAC..",
			"..PR.F....UP..",
			"..PR.V.....P..",
			"..BY.......B..",
			"..B........B..",
			"..P...P....P..",
			"..DBBBBBBBBD..",
		}},
		{y=2, rows={
			"..CCCCCAAAAC..",
			"..APPPCR..RP..",
			"..APPPCR..RP..",
			"..ABBBC....B..",
			"..ABBBC....B..",
			"..PPPPP....P..",
			"..TDDDDBBBBD..",
			"..ZZZPCAAAAC..",
			"..a..bPR..RP..",
			"......PR..RP..",
			"......B...YB..",
			"......B....B..",
			"......P....P..",
			"......DBBBBD..",
		}},
		{y=3, rows={
			".....cCAAAAC..",
			"......Pd..UP..",
			"......P....P..",
			"......B....B..",
			"......B....B..",
			"......P....P..",
			"......DBBBBD..",
			".....cCAAAAC..",
			"......PR..RP..",
			"......PR..RP..",
			"......B....B..",
			"......B....B..",
			"......P....P..",
			"......DBBBBD..",
		}},
		{y=4, rows={
			".....cCAAAAC..",
			"......PR..RP..",
			"......PR..RP..",
			"......BY...B..",
			"......B....B..",
			"......P....P..",
			"......DBBBBD..",
			".....cCAAAAC..",
			"......PJ..JP..",
			"......P...OP..",
			"......B....B..",
			"......B....B..",
			"......P....P..",
			"......DBBBBD..",
		}},
		{y=5, rows={
			".....cCCfCCC..",
			".....hAPiAPA..",
			"......APjAPA..",
			"......ABBBBA..",
			"......ABBBBA..",
			"......PPPPPP..",
			"......TDDDDT..",
			".......kfl....",
			"..............",
			".........m....",
			"..............",
			"..............",
			".......ZZZZ...",
			"..............",
		}},
		{y=6, rows={
			".......noq....",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
			"..............",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/weaponsmith", {
	palette = mpal({["A"] = "mcl_core:brick_block", ["B"] = "mcl_panes:pane_natural_flat", ["D"] = {name="mcl_stairs:stair_cobble_outer", p2=1}, ["I"] = {name="mcl_stairs:stair_cobble", p2=0}, ["J"] = {name="mcl_stairs:stair_cobble_outer", p2=0}, ["O"] = "mcl_colorblocks:hardened_clay", ["S"] = "mcl_core:stonebrickcarved", ["U"] = {name="mcl_stairs:stair_oak_inner", p2=3}, ["V"] = {name="mcl_stairs:stair_oak", p2=2}, ["Y"] = {name="mcl_anvils:anvil", p2=2}, ["Z"] = {name="mcl_grindstone:grindstone", p2=2}, a = {name="mcl_furnaces:furnace", p2=2}, b = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}, c = {name="mcl_stairs:stair_cobble", p2=1}, d = {name="mcl_stairs:stair_cobble", p2=3}, f = {name="mcl_stairs:stair_oak", p2=3}, h = {name="mcl_stairs:slab_stone_double", p2=0}, i = {name="mcl_stairs:stair_cobble_outer", p2=2}, j = {name="mcl_stairs:stair_cobble", p2=2}, k = {name="mcl_stairs:stair_cobble_outer", p2=3}, l = "mcl_pressureplates:pressure_plate_oak_on", m = {name="mcl_doors:door_oak_b_1", p2=3}, n = {name="mcl_doors:door_oak_t_1", p2=3}, o = {name="mcl_chests:chest_small", p2=3}, q = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}, r = "mcl_walls:cobble_7", s = "mcl_walls:cobble_0", t = {name="mcl_torches:torch_wall", p2=3, rot="wallmounted"}}),
	layers = {
		{y=0, rows={
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			".CCCCCCCCC.",
			".AAAAAACCC.",
			".AABBAACCC.",
		}},
		{y=1, rows={
			".AAAAAACCC.",
			".CCCCCCCCC.",
			".......DIJ.",
			".CCOOSCCCC.",
			".AUV.PYZaC.",
			".B...P...C.",
			".A.b.P.b.C.",
			".CCCCCCC.C.",
			".......c.d.",
		}},
		{y=2, rows={
			".COOOSCSCC.",
			".Af..P...h.",
			".B...B.....",
			".A...P.....",
			".CCCCCCCCC.",
			".......ijk.",
			".COOOSSCSC.",
			".AF..P...h.",
			".Al..P.....",
		}},
		{y=3, rows={
			".A...P.....",
			".CCCCCCCCC.",
			"...........",
			".COOOSCSCd.",
			".A...m.....",
			".A...n.....",
			".A...P.....",
			".CCCCCCCCC.",
			"...........",
		}},
		{y=4, rows={
			".COOOCSCSd.",
			".Ao..P.....",
			".A...P.....",
			".A.q.P.....",
			".CCCCCCCCC.",
			"...........",
			".CCCCCjjjS.",
			".LPPPL...r.",
			".LPBPL...s.",
		}},
		{y=5, rows={
			".LPPPLt..s.",
			".CCCCCCCCC.",
			"...........",
			"...........",
			"...........",
			"...........",
			".b.........",
			"...........",
			"...........",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/well", {
	palette = mpal({["A"] = "mcl_core:stonebrick", ["B"] = "mcl_walls:stonebrick_15", ["D"] = "mcl_walls:stonebrick_0", ["I"] = "mcl_lanterns:lantern_ceiling", ["J"] = {name="mcl_stairs:slab_oak", p2=0}, ["O"] = "mcl_core:gravel", ["S"] = {name="mcl_stairs:slab_oak_top", p2=0}}),
	layers = {
		{y=0, rows={
			"eeeeee",
			"eeeeee",
			"......",
			"......",
			"......",
			"......",
		}},
		{y=1, rows={
			"......",
			"......",
			"eAAAAe",
			"eAAAAe",
			".AAAA.",
			".B..B.",
		}},
		{y=2, rows={
			".D..D.",
			".DI.D.",
			".DF.D.",
			".JJJJ.",
			"eAAAAe",
			"eAOOAe",
		}},
		{y=3, rows={
			".A~~A.",
			"......",
			"......",
			"......",
			"......",
			".JSSJ.",
		}},
		{y=4, rows={
			"eAAAAe",
			"eAOOAe",
			".A~~A.",
			"......",
			"......",
			"......",
		}},
		{y=5, rows={
			"......",
			".JSSJ.",
			"eAAAAe",
			"eAAAAe",
			".AAAA.",
			".B..B.",
		}},
		{y=6, rows={
			".D..D.",
			".D..D.",
			".D..D.",
			".JJJJ.",
			"eeeeee",
			"eeeeee",
		}},
		{y=7, rows={
			"......",
			"......",
			"......",
			"......",
			"......",
			"......",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/lamp_post", {
	palette = mpal({["A"] = "mcl_lanterns:lantern_floor"}),
	layers = {
		{y=0, rows={
			"F",
		}},
		{y=1, rows={
			"F",
		}},
		{y=2, rows={
			"F",
		}},
		{y=3, rows={
			"A",
		}},
	},
})

----------------------------------------------------------------------
-- Ice spikes + mossy boulders (converted from Mineclonia
-- mcl_structures schematics; placed as feature zones with village
-- exclusion - see dispatch in mapgen.lua)
----------------------------------------------------------------------

blueprints.register("ice_spike/large", {
	palette = mpal({I = "mcl_core:packed_ice", M = "mcl_core:mossycobble", W = "mcl_core:snowblock", J = "mcl_core:blue_ice"}),
	layers = {
		{y=7, rows={
			".....",
			".....",
			".....",
			".....",
			"..I..",
		}},
		{y=8, rows={
			".III.",
			".....",
			".....",
			".....",
			".....",
		}},
		{y=9, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=10, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=11, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=12, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=13, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=14, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=15, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=16, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=17, rows={
			"IIIII",
			".III.",
			"..I..",
			"..I..",
			".....",
		}},
		{y=18, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=19, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=20, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=21, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=22, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=23, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=24, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=25, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			"IIIII",
		}},
		{y=26, rows={
			"IIIII",
			".III.",
			".III.",
			".III.",
			"..I..",
		}},
		{y=27, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=28, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=29, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=30, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=31, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=32, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=33, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=34, rows={
			".III.",
			".III.",
			".III.",
			".III.",
			".III.",
		}},
		{y=35, rows={
			"IIIII",
			".III.",
			"..I..",
			"..I..",
			".....",
		}},
		{y=43, rows={
			".....",
			".....",
			".....",
			".....",
			"..I..",
		}},
		{y=44, rows={
			".III.",
			".....",
			".....",
			".....",
			".....",
		}},
	},
})

blueprints.register("ice_spike/small", {
	palette = mpal({I = "mcl_core:packed_ice", M = "mcl_core:mossycobble", W = "mcl_core:snowblock", J = "mcl_core:blue_ice"}),
	layers = {
		{y=0, rows={
			"...I...",
			".......",
			".......",
			".......",
			".......",
			".......",
			".......",
		}},
		{y=1, rows={
			".......",
			".IIIII.",
			"..III..",
			"...I...",
			".......",
			".......",
			".......",
		}},
		{y=2, rows={
			".......",
			".......",
			".IIIII.",
			".IIIII.",
			"..III..",
			"..III..",
			"..III..",
		}},
		{y=3, rows={
			"..III..",
			".......",
			".......",
			"IIIIIII",
			".IIIII.",
			".IIIII.",
			"..III..",
		}},
		{y=4, rows={
			"..III..",
			"..III..",
			"...I...",
			"...I...",
			".IIIII.",
			".IIIII.",
			"..III..",
		}},
		{y=5, rows={
			"..III..",
			"..III..",
			"..III..",
			".......",
			".......",
			".IIIII.",
			"..III..",
		}},
		{y=6, rows={
			"...I...",
			".......",
			".......",
			".......",
			".......",
			".......",
			"...I...",
		}},
	},
})

blueprints.register("boulder/large", {
	palette = mpal({I = "mcl_core:packed_ice", M = "mcl_core:mossycobble", W = "mcl_core:snowblock", J = "mcl_core:blue_ice"}),
	layers = {
		{y=0, rows={
			".M.",
			".M.",
			"MMM",
		}},
		{y=1, rows={
			".M.",
			"MMM",
			"MMM",
		}},
		{y=2, rows={
			"MMM",
			"MMM",
			".M.",
		}},
		{y=3, rows={
			".M.",
			"MMM",
			".M.",
		}},
	},
})

blueprints.register("boulder/small", {
	palette = mpal({I = "mcl_core:packed_ice", M = "mcl_core:mossycobble", W = "mcl_core:snowblock", J = "mcl_core:blue_ice"}),
	layers = {
		{y=0, rows={
			"MM",
			"MM",
		}},
		{y=1, rows={
			"MM",
			"MM",
		}},
		{y=2, rows={
			"MM",
			"MM",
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
