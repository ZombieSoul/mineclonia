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
-- schematics (WTFPL/CC content authored for this game; NO Mojang assets).

blueprints.register("village/small_house_1", {
	palette = mpal({["A"] = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}, ["B"] = "mcl_stairs:slab_oak", ["D"] = "mcl_stairs:slab_oak_top", ["I"] = {name="mcl_stairs:stair_oak", p2=20}, ["J"] = {name="mcl_beds:bed_red_top", p2=3}, ["O"] = {name="mcl_beds:bed_red_bottom", p2=3}, ["S"] = "mcl_flowerpots:flower_pot_oxeye_daisy", ["U"] = "mcl_stairs:slab_cobble", ["V"] = "mcl_core:stonebrickcarved", ["Y"] = "mcl_core:glass", ["Z"] = {name="mcl_stairs:stair_cobble", p2=1}, a = {name="mcl_doors:door_oak_b_1", p2=0}, b = {name="mcl_doors:door_oak_t_1", p2=0}, c = {name="mcl_stairs:stair_cobble_outer", p2=2}, d = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}}),
	layers = {
		{y=0, rows={
			".........",
			"..CCCCC..",
			"..CCCCC..",
			"..CCVCC..",
			"..CCCCC..",
			".ZCCCCCZ.",
			".cZZZZZc.",
			".........",
		}},
		{y=1, rows={
			".........",
			"..LPPPL..",
			"..PJODP..",
			"..P   P..",
			"..P   P..",
			"..LPaPL..",
			".........",
			".........",
		}},
		{y=2, rows={
			".........",
			"  LPPPL  ",
			"  P  SP  ",
			"  Y   Y  ",
			"  P   P  ",
			"  LYbYL  ",
			"         ",
			".........",
		}},
		{y=3, rows={
			"....A....",
			"  LPPPL  ",
			"  P   P  ",
			"  P   P  ",
			"  P   P  ",
			"  LPPPL  ",
			"  d   d  ",
			".........",
		}},
		{y=4, rows={
			"..BDIDB..",
			" BPCTCPB ",
			" BC   CB ",
			" BP   PB ",
			" BC   CB ",
			" BPCTCPB ",
			"  BBIBB  ",
			".........",
		}},
		{y=5, rows={
			".........",
			"   PCP   ",
			"   C C   ",
			"   P P   ",
			"   C C   ",
			"   PCP   ",
			"         ",
			".........",
		}},
		{y=6, rows={
			".........",
			"    B    ",
			"    U    ",
			"    B    ",
			"    U    ",
			"    B    ",
			"         ",
			".........",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/small_house_2", {
	palette = mpal({["A"] = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}, ["B"] = "mcl_stairs:slab_oak_top", ["D"] = {name="mcl_beds:bed_red_top", p2=3}, ["I"] = {name="mcl_beds:bed_red_bottom", p2=3}, ["J"] = {name="mcl_beds:bed_pink_bottom", p2=1}, ["O"] = {name="mcl_beds:bed_pink_top", p2=1}, ["S"] = "mcl_stairs:slab_stone_top", ["U"] = {name="mcl_flowerpots:flower_pot_blue_orchid", p2=1}, ["V"] = "mcl_core:stonebrickcarved", ["Y"] = "mcl_core:glass", ["Z"] = "mcl_walls:cobble_12", a = "mcl_walls:cobble_6", b = {name="mcl_stairs:stair_cobble", p2=1}, c = {name="mcl_doors:door_oak_b_2", p2=2}, d = {name="mcl_doors:door_oak_t_2", p2=2}, e = {name="mcl_stairs:stair_cobble_outer", p2=2}, f = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}}),
	layers = {
		{y=0, rows={
			"...........",
			"..CCCCCCC..",
			"..CCCCCCC..",
			"..CCCVCCC..",
			"..CCCCCCC..",
			".bCCCCCCCb.",
			".ebbbbbbbe.",
			"...........",
		}},
		{y=1, rows={
			"...........",
			"..LPPPPPL..",
			"..LDI JOL..",
			"..L     L..",
			"..LB   BL..",
			"..LCCcCCL..",
			"...........",
			"...........",
		}},
		{y=2, rows={
			"...........",
			"  LPPPPPL  ",
			"  L  S  L  ",
			"  Y     Y  ",
			"  LU   UL  ",
			"  LCYdYCL  ",
			"           ",
			"...........",
		}},
		{y=3, rows={
			".....A.....",
			"  LPPPPPL  ",
			"  L  U  L  ",
			"  Y     Y  ",
			"  L     L  ",
			"  LCPPPCL  ",
			"  f     f  ",
			"...........",
		}},
		{y=4, rows={
			".BBBBBBBBB.",
			" BCCCCCCCB ",
			" BC     CB ",
			" BC     CB ",
			" BCZ   aCB ",
			" BCLLCLLCB ",
			" BBBBBBBBB ",
			"...........",
		}},
		{y=5, rows={
			"...........",
			"  LPPPPPL  ",
			"  P     P  ",
			"  P     P  ",
			"  PT   TP  ",
			"  LPPPPPL  ",
			"           ",
			"...........",
		}},
		{y=6, rows={
			"...........",
			"           ",
			"   LPPPL   ",
			"   PLLLP   ",
			"   LPPPL   ",
			"           ",
			"           ",
			"...........",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/medium_house", {
	palette = mpal({["A"] = "mcl_core:glass", ["B"] = "mcl_core:andesite_smooth", ["D"] = "mcl_core:stonebrick", ["I"] = {name="mcl_stairs:stair_oak", p2=3}, ["J"] = "mcl_crafting_table:crafting_table", ["O"] = {name="mcl_torches:torch_wall", p2=2, rot="wallmounted"}, ["S"] = "mcl_stairs:slab_oak_top", ["U"] = {name="mcl_beds:bed_brown_top", p2=2}, ["V"] = {name="mcl_stairs:stair_oak_outer", p2=1}, ["Y"] = {name="mcl_beds:bed_brown_bottom", p2=2}, ["Z"] = {name="mcl_chests:chest_small", p2=1}, a = {name="mcl_torches:torch_wall", p2=3, rot="wallmounted"}, b = "mcl_lanterns:lantern_floor", c = {name="mcl_beds:bed_red_top", p2=3}, d = {name="mcl_beds:bed_red_bottom", p2=3}, e = "mcl_core:stonebrickcarved", f = "mcl_armor_stand:armor_stand", g = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}, h = {name="mcl_beds:bed_white_top", p2=3}, i = {name="mcl_beds:bed_white_bottom", p2=3}, j = {name="mcl_beds:bed_lime_bottom", p2=1}, k = {name="mcl_beds:bed_lime_top", p2=1}, l = {name="mcl_doors:door_oak_b_1", p2=0}, m = {name="mcl_doors:door_oak_t_1", p2=0}, n = {name="mcl_stairs:stair_andesite_smooth", p2=1}, o = "mcl_lanterns:lantern_ceiling", q = {name="mcl_stairs:stair_andesite_smooth_outer", p2=2}}),
	layers = {
		{y=0, rows={
			"...........",
			"..CCCCCCC..",
			"..CCCCCCC..",
			"..CCCCCCC..",
			"..CCCCCCC..",
			"..CPPPPPC..",
			"..CPPePPC..",
			"..CPPPPPC..",
			"..CPPPPPC..",
			"..CCCBCCC..",
			"..nBBBBBn..",
			"..qnnnnnq..",
			"...........",
		}},
		{y=1, rows={
			"...........",
			"..PCCCCCP..",
			"..CDI  JC..",
			"..CDD   C..",
			"..CDD  ZC..",
			"..CR    C..",
			"..C    IC..",
			"..C     C..",
			"..Cf   IC..",
			"..PCClCCP..",
			"...     ...",
			"...........",
			"...........",
		}},
		{y=2, rows={
			"...........",
			"  PCAAACP  ",
			"  CI   OC  ",
			"  CSD   C  ",
			"  CDD   C  ",
			"  Ab    A  ",
			"  A     A  ",
			"  A     A  ",
			"  C    gC  ",
			"  PCAmACP  ",
			"           ",
			"           ",
			"...........",
		}},
		{y=3, rows={
			"...........",
			"  PCBBBCP  ",
			"  C   SSC  ",
			"  C ISSSC  ",
			"  CPPSSSC  ",
			"  BSSSSSB  ",
			"  BSSSSSB  ",
			"  BSSSSSB  ",
			"  CSSSSSC  ",
			"  PBBBBBP  ",
			"  o     o  ",
			"           ",
			"...........",
		}},
		{y=4, rows={
			"...........",
			"  PCCCCCP  ",
			"  C    UC  ",
			"  C    YC  ",
			"  C     C  ",
			"  Ccd   C  ",
			"  C     C  ",
			"  C     C  ",
			"  Chi jkC  ",
			"  PCCCCCP  ",
			"  nnnnnnn  ",
			"           ",
			"...........",
		}},
		{y=5, rows={
			"...........",
			"  PCAAACP  ",
			"  C     C  ",
			"  C     C  ",
			"  C     C  ",
			"  A     A  ",
			"  A     A  ",
			"  A     A  ",
			"  C     C  ",
			"  PCAAACP  ",
			"           ",
			"           ",
			"...........",
		}},
		{y=6, rows={
			"...........",
			"  PCBBBCP  ",
			"  C     C  ",
			"  C     C  ",
			"  Ca   OC  ",
			"  B     B  ",
			"  B     B  ",
			"  B     B  ",
			"  C     C  ",
			"  PBBBBBP  ",
			"           ",
			"           ",
			"...........",
		}},
		{y=7, rows={
			"...........",
			"  P     P  ",
			"   CCCCC   ",
			"   C   C   ",
			"   CCCCC   ",
			"   CCCCC   ",
			"   C   C   ",
			"   C   C   ",
			"   CCCCC   ",
			"  P     P  ",
			"           ",
			"           ",
			"...........",
		}},
		{y=8, rows={
			"...........",
			"  T     T  ",
			"   VIIIV   ",
			"   IAAAI   ",
			"   IPPPI   ",
			"   IPPPI   ",
			"   IAAAI   ",
			"   IAAAI   ",
			"   VIIIV   ",
			"  T     T  ",
			"           ",
			"           ",
			"...........",
		}},
		{y=9, rows={
			"...........",
			"           ",
			"           ",
			"           ",
			"    VIV    ",
			"    VIV    ",
			"           ",
			"           ",
			"           ",
			"           ",
			"           ",
			"           ",
			"...........",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/butcher_shop", {
	palette = mpal({["A"] = "mcl_core:dirt_with_grass", ["B"] = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}, ["D"] = "mcl_fences:oak_fence_gate", ["I"] = "mcl_panes:pane_natural_flat", ["J"] = "mcl_panes:bar_flat", ["O"] = {name="mcl_stairs:stair_oak_outer", p2=1}, ["S"] = {name="mcl_stairs:stair_oak", p2=0}, ["U"] = {name="mcl_smoker:smoker", p2=1}, ["V"] = "mcl_pressureplates:pressure_plate_oak_off", ["Y"] = "mcl_itemframes:frame", ["Z"] = "mcl_stairs:slab_stone", a = "mcl_core:stonebrickcarved", b = "mcl_core:ladder", c = {name="mcl_doors:door_oak_b_1", p2=2}, d = {name="mcl_doors:door_oak_t_1", p2=2}, e = {name="mcl_stairs:stair_cobble", p2=1}, f = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}, g = "mcl_doors:trapdoor_oak_open", h = {name="mcl_stairs:stair_cobble_outer", p2=2}}),
	layers = {
		{y=0, rows={
			"........",
			".CCCCCC.",
			".CAAAAC.",
			".CAAAAC.",
			".CAAAAC.",
			".CAAAAC.",
			".CCCCCC.",
			".CCCCCC.",
			".CCaCCC.",
			".CCCCCC.",
			".CCCCCC.",
			".eCCCe..",
			".heeeh..",
			"........",
		}},
		{y=1, rows={
			"........",
			".FFFFFF.",
			".F    F.",
			".F    F.",
			".F    F.",
			".F    F.",
			".CDPPPC.",
			".P  UFP.",
			".P    P.",
			".Pb SSP.",
			".CPcPPC.",
			".      .",
			". ...  .",
			"........",
		}},
		{y=2, rows={
			"........",
			" T    T ",
			"        ",
			"        ",
			"        ",
			"        ",
			" C PIIC ",
			" P   VP ",
			" I    I ",
			" Pb   P ",
			" CPdPPC ",
			" fY YYf ",
			"        ",
			"........",
		}},
		{y=3, rows={
			"........",
			"        ",
			"        ",
			"        ",
			"        ",
			" B    B ",
			" CPPPPC ",
			" P  Y P ",
			" P   YP ",
			" Pb Y P ",
			" CP PPC ",
			"   g    ",
			"        ",
			"........",
		}},
		{y=4, rows={
			"........",
			"        ",
			"        ",
			"        ",
			"        ",
			"        ",
			" LJJJJL ",
			" JZZZZJ ",
			" JZZZZJ ",
			" JbZZZJ ",
			" LJJJJL ",
			"        ",
			"        ",
			"........",
		}},
		{y=5, rows={
			"........",
			"        ",
			"        ",
			"        ",
			"        ",
			"        ",
			" OSSSSO ",
			" S    S ",
			" S    S ",
			" Sb   S ",
			" OSSSSO ",
			"        ",
			"        ",
			"........",
		}},
		{y=6, rows={
			"........",
			"        ",
			"        ",
			"        ",
			"        ",
			"        ",
			"  SSSS  ",
			" S  Y S ",
			" S    S ",
			" S    S ",
			"  SSSS  ",
			"        ",
			"        ",
			"........",
		}},
		{y=7, rows={
			"........",
			"        ",
			"        ",
			"        ",
			"        ",
			"        ",
			"        ",
			"  CCCC  ",
			"  CCCC  ",
			"  CCCC  ",
			"        ",
			"        ",
			"        ",
			"........",
		}},
		{y=8, rows={
			"........",
			"        ",
			"        ",
			"        ",
			"        ",
			"        ",
			"        ",
			"        ",
			"        ",
			"        ",
			"        ",
			"        ",
			"        ",
			"........",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/library", {
	palette = mpal({["A"] = "mcl_core:stonebrick", ["B"] = "mcl_core:glass", ["D"] = "mcl_stairs:slab_oak", ["I"] = {name="mcl_lectern:lectern", p2=2}, ["J"] = "mcl_stairs:slab_oak_top", ["O"] = "mcl_flowerpots:flower_pot_blue_orchid", ["S"] = "mcl_lanterns:lantern_ceiling", ["U"] = {name="mcl_stairs:stair_oak", p2=1}, ["V"] = "mcl_pressureplates:pressure_plate_oak_on", ["Y"] = "mcl_lanterns:lantern_floor", ["Z"] = "mcl_flowerpots:flower_pot_tulip_white", a = "mcl_flowerpots:flower_pot_tulip_pink", b = "mcl_core:stonebrickcarved", c = "mcl_flowerpots:flower_pot_tulip_red", d = {name="mcl_doors:door_oak_b_1", p2=2}, e = {name="mcl_doors:door_oak_t_1", p2=2}, f = {name="mcl_stairs:stair_stonebrick", p2=1}, g = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}, h = {name="mcl_stairs:stair_stonebrick_outer", p2=2}}),
	layers = {
		{y=0, rows={
			"..............",
			". CCCCCCCCCC..",
			". CAAAAAAAAC..",
			". CAAACAAAAC..",
			". CCCCCAAAAC..",
			". UUUPCAAAAC..",
			".    UCAAAAC..",
			".    UCAAAAC..",
			".    UCAAAAC..",
			".    UCAAAAC..",
			".    UCCbCCC..",
			".     .fbf....",
			".     .hfh....",
			"..............",
		}},
		{y=1, rows={
			"..............",
			". APPPPPPPPA .",
			". PR     IJP .",
			". PR F    UP .",
			". APPPCR  RP .",
			". Z  aPR  RP .",
			".     PU  UP .",
			".     PR  RP .",
			".     PR  RP .",
			".     PJ  JP .",
			".    cAPdAPA .",
			".            .",
			".       .    .",
			"..............",
		}},
		{y=2, rows={
			"..............",
			"  APPPPPPPPA  ",
			"  PR      OP  ",
			"  PR V     P  ",
			"  APPPCR  RP  ",
			"      PR  RP  ",
			"      P    P  ",
			"      PR  RP  ",
			"      PR  RP  ",
			"      P   OP  ",
			"      APeAPA  ",
			"         g    ",
			"              ",
			"..............",
		}},
		{y=3, rows={
			"..............",
			"  ABBBBBBBBA  ",
			"  B        B  ",
			"  BY       B  ",
			"  ABBBC    B  ",
			"      B   YB  ",
			"      B    B  ",
			"      B    B  ",
			"      BY   B  ",
			"      B    B  ",
			"      ABBBBA  ",
			"              ",
			"              ",
			"..............",
		}},
		{y=4, rows={
			"..............",
			"  ABBBBBBBBA  ",
			"  B   S    B  ",
			"  B        B  ",
			"  ABBBC    B  ",
			"      B    B  ",
			"      B    B  ",
			"      B    B  ",
			"      B    B  ",
			"      B    B  ",
			"      ABBBBA  ",
			"              ",
			"              ",
			"..............",
		}},
		{y=5, rows={
			"..............",
			"  PPPPPPPPPP  ",
			"  P   P    P  ",
			"  P   P    P  ",
			"  PPPPP    P  ",
			"      P    P  ",
			"      P    P  ",
			"      P    P  ",
			"      P    P  ",
			"      P    P  ",
			"      PPPPPP  ",
			"       UUUU   ",
			"              ",
			"..............",
		}},
		{y=6, rows={
			"..............",
			"  TDDDDDDDDT  ",
			"  DBBBBBBBBD  ",
			"  DBBBBBBBBD  ",
			"  TDDDDBBBBD  ",
			"      DBBBBD  ",
			"      DBBBBD  ",
			"      DBBBBD  ",
			"      DBBBBD  ",
			"      DBBBBD  ",
			"      TDDDDT  ",
			"              ",
			"              ",
			"..............",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/weaponsmith", {
	palette = mpal({["A"] = "mcl_core:brick_block", ["B"] = "mcl_panes:pane_natural_flat", ["D"] = {name="mcl_stairs:stair_cobble_outer", p2=1}, ["I"] = {name="mcl_stairs:stair_cobble", p2=0}, ["J"] = "mcl_colorblocks:hardened_clay", ["O"] = "mcl_core:stonebrickcarved", ["S"] = {name="mcl_stairs:stair_oak_inner", p2=3}, ["U"] = {name="mcl_stairs:stair_oak", p2=2}, ["V"] = {name="mcl_anvils:anvil", p2=2}, ["Y"] = {name="mcl_grindstone:grindstone", p2=2}, ["Z"] = {name="mcl_furnaces:furnace", p2=2}, a = {name="mcl_torches:torch_wall", p2=5, rot="wallmounted"}, b = "mcl_stairs:slab_stone_double", c = "mcl_pressureplates:pressure_plate_oak_on", d = {name="mcl_doors:door_oak_b_1", p2=3}, e = {name="mcl_doors:door_oak_t_1", p2=3}, f = {name="mcl_chests:chest_small", p2=3}, g = {name="mcl_torches:torch_wall", p2=4, rot="wallmounted"}, h = "mcl_walls:cobble_7", i = "mcl_walls:cobble_0", j = {name="mcl_torches:torch_wall", p2=3, rot="wallmounted"}}),
	layers = {
		{y=0, rows={
			"...........",
			".CCCCCCCCC.",
			".CCJJOCCCC.",
			".CJJJOCOCC.",
			".CJJJOOCOC.",
			".CJJJOCOCI.",
			".CJJJCOCOI.",
			".CCCCCIIIO.",
			"...........",
		}},
		{y=1, rows={
			"...........",
			".AAAAAACCC.",
			".ASU PVYZC.",
			".AU  P   b.",
			".AF  P   b.",
			".A   d    .",
			".Af  P    .",
			".LPPPL...h.",
			"...........",
		}},
		{y=2, rows={
			"...........",
			" AABBAACCC ",
			" B   P   C ",
			" B   B     ",
			" Ac  P     ",
			" A   e     ",
			" A   P     ",
			" LPBPL   i ",
			"...........",
		}},
		{y=3, rows={
			"...........",
			" AAAAAACCC ",
			" A a P a C ",
			" A   P     ",
			" A   P     ",
			" A   P     ",
			" A g P     ",
			" LPPPLj  i ",
			".a.........",
		}},
		{y=4, rows={
			"...........",
			" CCCCCCCCC ",
			" CCCCCCC C ",
			" CCCCCCCCC ",
			" CCCCCCCCC ",
			" CCCCCCCCC ",
			" CCCCCCCCC ",
			" CCCCCCCCC ",
			"...........",
		}},
		{y=5, rows={
			"...........",
			"       DID ",
			"       I I ",
			"       DID ",
			"           ",
			"           ",
			"           ",
			"           ",
			"...........",
		}},
	},
})

----------------------------------------------------------------------

blueprints.register("village/well", {
	palette = mpal({["A"] = "mcl_core:dirt", ["B"] = "mcl_core:stonebrick", ["D"] = "mcl_walls:stonebrick_15", ["I"] = "mcl_walls:stonebrick_0", ["J"] = "mcl_lanterns:lantern_ceiling", ["O"] = "mcl_stairs:slab_oak", ["S"] = "mcl_core:gravel", ["U"] = "mcl_stairs:slab_oak_top"}),
	layers = {
		{y=0, rows={
			"AAAAAA",
			"ABBBBA",
			"ABBBBA",
			"ABBBBA",
			"ABBBBA",
			"AAAAAA",
		}},
		{y=1, rows={
			"AAAAAA",
			"ABBBBA",
			"ABSSBA",
			"ABSSBA",
			"ABBBBA",
			"AAAAAA",
		}},
		{y=2, rows={
			"......",
			".BBBB.",
			".B~~B.",
			".B~~B.",
			".BBBB.",
			"......",
		}},
		{y=3, rows={
			"......",
			".D..D.",
			"..  ..",
			"..  ..",
			".D..D.",
			"......",
		}},
		{y=4, rows={
			"......",
			" I  I ",
			"      ",
			"      ",
			" I  I ",
			"......",
		}},
		{y=5, rows={
			"......",
			" IJ I ",
			"      ",
			"      ",
			" I  I ",
			"......",
		}},
		{y=6, rows={
			"......",
			" IF I ",
			"      ",
			"      ",
			" I  I ",
			"......",
		}},
		{y=7, rows={
			"......",
			" OOOO ",
			" OUUO ",
			" OUUO ",
			" OOOO ",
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
-- mcl_structures schematics; placed as per-column feature zones with
-- village exclusion - see dispatch in mapgen.lua)
----------------------------------------------------------------------

blueprints.register("ice_spike/large", {
	palette = mpal({I = "mcl_core:packed_ice", M = "mcl_core:mossycobble", W = "mcl_core:snowblock", J = "mcl_core:blue_ice"}),
	layers = {
		{y=0, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=1, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=2, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=3, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=4, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=5, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=6, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=7, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=8, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=9, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=10, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=11, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=12, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=13, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=14, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=15, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=16, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=17, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=18, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=19, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=20, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=21, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=22, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=23, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=24, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=25, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=26, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=27, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=28, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=29, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=30, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=31, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=32, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=33, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=34, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=35, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=36, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=37, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=38, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=39, rows={
			"..I..",
			".III.",
			"IIIII",
			".III.",
			"..I..",
		}},
		{y=40, rows={
			".III.",
			"IIIII",
			"IIIII",
			"IIIII",
			".III.",
		}},
		{y=41, rows={
			".....",
			".III.",
			".III.",
			".III.",
			".....",
		}},
		{y=42, rows={
			".....",
			"..I..",
			".III.",
			"..I..",
			".....",
		}},
		{y=43, rows={
			".....",
			"..I..",
			".III.",
			"..I..",
			".....",
		}},
		{y=44, rows={
			".....",
			".....",
			"..I..",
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
			".IIIII.",
			".IIIII.",
			"IIIIIII",
			".IIIII.",
			".IIIII.",
			"...I...",
		}},
		{y=1, rows={
			".......",
			"..III..",
			".IIIII.",
			".IIIII.",
			".IIIII.",
			"..III..",
			".......",
		}},
		{y=2, rows={
			".......",
			"...I...",
			"..III..",
			".IIIII.",
			"..III..",
			"...I...",
			".......",
		}},
		{y=3, rows={
			".......",
			".......",
			"..III..",
			"..III..",
			"..III..",
			".......",
			".......",
		}},
		{y=4, rows={
			".......",
			".......",
			"..III..",
			"..III..",
			"..III..",
			".......",
			".......",
		}},
		{y=5, rows={
			".......",
			".......",
			"..III..",
			"..III..",
			"..III..",
			".......",
			".......",
		}},
		{y=6, rows={
			".......",
			".......",
			".......",
			"...I...",
			".......",
			".......",
			".......",
		}},
		{y=7, rows={
			".......",
			".......",
			".......",
			"...I...",
			".......",
			".......",
			".......",
		}},
	},
})

blueprints.register("boulder/large", {
	palette = mpal({I = "mcl_core:packed_ice", M = "mcl_core:mossycobble", W = "mcl_core:snowblock", J = "mcl_core:blue_ice"}),
	layers = {
		{y=0, rows={
			".M.",
			"MMM",
			".M.",
		}},
		{y=1, rows={
			".M.",
			"MMM",
			".M.",
		}},
		{y=2, rows={
			"MMM",
			"MMM",
			"MMM",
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
