-- PORT: mcl_levelgen_shim (CORE) already owns the POI-registry half of
-- this namespace, which the villager/golem AI in mobs_mc queries. Extend
-- that table rather than replacing it (upstream, with no shim, does
-- `mcl_villages = {}` and gets the same functions from pois.lua).
mcl_villages = rawget(_G, "mcl_villages") or {}
mcl_villages.modpath = core.get_modpath(core.get_current_modname())

------------------------------------------------------------------------
-- VENDORED from upstream Mineclonia mods/MAPGEN/mcl_villages (classic
-- generator), revision 0104c4cc73. The algorithm files are upstream's,
-- unmodified; every deviation is gathered in this file and marked PORT.
------------------------------------------------------------------------

-- PORT: the newer levelgen-based generator (pois.lua, schemgen.lua,
-- lg_register.lua) is built on mcl_levelgen internals and is not vendored.
dofile(mcl_villages.modpath.."/const.lua")
dofile(mcl_villages.modpath.."/utils.lua")
dofile(mcl_villages.modpath.."/foundation.lua")
dofile(mcl_villages.modpath.."/buildings.lua")
dofile(mcl_villages.modpath.."/paths.lua")
dofile(mcl_villages.modpath.."/api.lua")

--
-- load settlements on server
--
mcl_villages.grundstellungen()

local S = core.get_translator(core.get_current_modname())

------------------------------------------------------------------------
-- PORT: biome names. The upstream material/crop tables are keyed by the
-- Minecraft biome names of mcl_levelgen; the density engine registers its
-- biomes under shorter names, so map ours onto the same material keys.
------------------------------------------------------------------------
local port_biome_materials = {
	taiga = "spruce",
	snowy_tundra = "spruce",
	mountains = "spruce",
	jungle = "jungle",
	desert = "desert",
	savanna = "acacia",
}
for biome, material in pairs(port_biome_materials) do
	mcl_villages.biome_map[biome] = material
end

------------------------------------------------------------------------
-- PORT: wall nodes. Our mcl_walls predates upstream's *_short_pillar
-- variants (which upstream's schematics now use); substitute the plain
-- pillar so mcl_walls.update_wall can derive the real connections.
------------------------------------------------------------------------
local upstream_substitute_materials = mcl_villages.substitute_materials
function mcl_villages.substitute_materials(pos, schem_lua, pr)
	local modified = upstream_substitute_materials(pos, schem_lua, pr)
	return (modified:gsub('"mcl_walls:([%w_]+)_short_pillar"', '"mcl_walls:%1_0"'))
end

------------------------------------------------------------------------
-- on map generation, try to build a settlement
--
local function build_a_settlement(minp, maxp, blockseed)
	if mcl_villages.village_exists(blockseed) then
		return
	end

	local pr = PcgRandom(blockseed)

	local settlement_info, grid = mcl_villages.create_site_plan_new(minp, maxp, pr)

	if not settlement_info then
		return
	end

	mcl_villages.terraform_new(settlement_info, grid)
	mcl_villages.place_schematics_new(settlement_info, pr, blockseed)

	-- TODO when run here core.find_path regularly fails :(
	--mcl_villages.paths_new(blockseed)
	--core.log("info", "Completed village for " .. core.pos_to_string(minp))

	mcl_villages.add_village(blockseed, settlement_info)

	for _, on_village_placed_callback in pairs(mcl_villages.on_village_placed) do
		on_village_placed_callback(settlement_info, blockseed)
	end

	-- PORT: upstream only logs at info level; an action-level summary
	-- makes village generation observable in default logs.
	core.log("action", string.format("[mcl_villages] built village with %d structures around %s (blockseed %d)",
		#settlement_info, core.pos_to_string(settlement_info[1]["pos"]), blockseed))
end

------------------------------------------------------------------------
-- PORT: village trigger.
--
-- Upstream rolls one village per mapgen chunk from its on_generated
-- hook. In the density engine, structure placement is decided by the
-- feature-zone scan on the emerge thread (spacing, surface and water
-- gates), which hands the anchor to this mod over IPC. The server thread
-- then emerges the village's surroundings and runs the same builder
-- upstream runs from its emerge_area callback.
------------------------------------------------------------------------

local IPC_PREFIX = "mcl_villages:request:"

-- Shared with the emerge thread through request.lua (any Lua state may
-- dofile it; it only touches core.ipc_*).
mcl_villages.enqueue_request = dofile(mcl_villages.modpath.."/request.lua")

local served = 0

local function schedule_village(req)
	local blockseed = math.floor(req.seed) % 2147483647
	local minp = { x = req.x - 40, y = req.y - 40, z = req.z - 40 }
	local maxp = { x = req.x + 39, y = req.y + 39, z = req.z + 39 }
	local big_minp = vector.offset(minp, -16, -16, -16)
	local big_maxp = vector.offset(maxp, 16, 16, 16)

	core.emerge_area(big_minp, big_maxp, function(_, _, calls_remaining)
		if calls_remaining >= 1 then
			return
		end
		local ok, err = pcall(core.with_dimension, "overworld",
			build_a_settlement, minp, maxp, blockseed)
		if not ok then
			core.log("error", "[mcl_villages] village build failed at "
				.. core.pos_to_string(vector.new(req.x, req.y, req.z)) .. ": " .. tostring(err))
		end
	end)
end

core.register_globalstep(function()
	-- Take the requests in order of their slots. A slot whose number is
	-- reserved but whose request is not written yet ends this pass: the
	-- mapgen thread is between the two, and the request comes next step.
	while true do
		local req = core.ipc_get(IPC_PREFIX .. (served + 1))
		if req == nil then
			break
		end
		served = served + 1
		core.ipc_set(IPC_PREFIX .. served, nil)
		if type(req) == "table" and req.x and req.y and req.z and req.seed then
			-- Villages are overworld features; a globalstep has no
			-- dimension context of its own.
			core.with_dimension("overworld", schedule_village, req)
		end
	end
end)

-- Disable natural generation in singlenode.
local mg_name = core.get_mapgen_setting("mg_name")
if mg_name == "singlenode" then
	-- PORT: nothing to roll here; the density engine decides placement.
end

core.register_chatcommand("village", {
	privs = { server = true },
	params = "[seed]",
	description = S("Build a village around you"),
	func = function(pn, p)
		local pl = core.get_player_by_name(pn)
		if not pl then
			return false, S("No player.")
		end
		local pos = vector.round(pl:get_pos())
		local seed = tonumber(p) or math.random(1, 2147483646)
		schedule_village({ x = pos.x, y = pos.y, z = pos.z, seed = seed })
		return true, S("Village @1 queued at @2", seed, core.pos_to_string(pos))
	end,
})

-- This is a light source so that lamps don't get placed near it
core.register_node("mcl_villages:village_block", {
	drawtype = "airlike",
	groups = { not_in_creative_inventory = 1 },
	light_source = 14,

	-- Somethings don't work reliably when done in the map building
	-- so we use a timer to run them later when they work more reliably
	-- e.g. spawning mobs, running core.find_path
	on_timer = function(pos, _)
		local meta = core.get_meta(pos)
		local blockseed = meta:get_string("blockseed")
		local node_type = meta:get_string("node_type")
		core.swap_node(pos, { name = node_type })
		mcl_villages.post_process_village(blockseed)
		return false
	end,
})

-- TODO This should be removed in the future once all villages using it have been generated.
-- This is a light source so that lamps don't get placed near it
core.register_node("mcl_villages:building_block", {
	drawtype = "airlike",
	groups = { not_in_creative_inventory = 1 },
	light_source = 14,

	-- Somethings don't work reliably when done in the map building
	-- so we use a timer to run them later when they work more reliably
	-- e.g. spawning mobs, running core.find_path
	on_timer = function(pos, _)
		local meta = core.get_meta(pos)
		local minp = core.string_to_pos(meta:get_string("minp"))
		local maxp = core.string_to_pos(meta:get_string("maxp"))
		local node_type = meta:get_string("node_type")
		local blockseed = meta:get_string("blockseed")
		local has_beds = meta:get_int("has_beds") > 0 and true or false
		local has_jobs = meta:get_int("has_jobs") > 0 and true or false
		local is_belltower = meta:get_int("is_belltower") > 0 and true or false
		local bell_pos = core.string_to_pos(meta:get_string("bell_pos"))
		core.get_node_timer(pos):stop()
		core.swap_node(pos, { name = node_type })
		mcl_villages.post_process_building(minp, maxp, blockseed, has_beds, has_jobs, is_belltower, bell_pos)
		return false
	end,
})

-- This should not run if the timer for the bell is still active
-- But how we would know that ...
core.register_lbm({
	name = "mcl_villages:clear_remains",
	run_at_every_load = true,
	nodenames = { "mcl_villages:no_paths" },
	action = core.remove_node,
})

core.register_abm({
	label = "cleanup_forced_blocks",
	nodenames = { "group:bed" },
	interval = 180,
	chance = 2,
	action = function(pos)
		local bell_pos = core.pos_to_string(pos)
		if
			mcl_villages.forced_blocks[bell_pos]
			and mcl_villages.forced_blocks[bell_pos] < core.get_us_time() - 10000000
		then
			core.forceload_free_block(pos, true)
			mcl_villages.forced_blocks[bell_pos] = nil
		end
	end,
})

-- This makes the temporary node invisble unless in creative mode
local drawtype = "airlike"
if core.is_creative_enabled("") then
	drawtype = "glasslike"
end

core.register_node("mcl_villages:no_paths", {
	description = S(
		"Prevent paths from being placed during villager generation. Replaced by air after village path generation"
	),
	paramtype = "light",
	drawtype = drawtype,
	inventory_image = "mcl_core_barrier.png",
	wield_image = "mcl_core_barrier.png",
	tiles = { "mcl_core_barrier.png" },
	is_ground_content = false,
	groups = { creative_breakable = 1, not_solid = 1, not_in_creative_inventory = 1 },
})

core.register_node("mcl_villages:path_endpoint", {
	description = S("Mark the node as a good place for paths to connect to"),
	is_ground_content = false,
	tiles = { "wool_white.png" },
	wield_image = "wool_white.png",
	wield_scale = { x = 1, y = 1, z = 0.5 },
	groups = { handy = 1, supported_node = 1, not_in_creative_inventory = 1 },
	sounds = mcl_sounds.node_sound_wool_defaults(),
	paramtype = "light",
	sunlight_propagates = true,
	drawtype = "nodebox",
	node_box = {
		type = "fixed",
		fixed = {
			{ -8 / 16, -8 / 16, -8 / 16, 8 / 16, -7 / 16, 8 / 16 },
		},
	},
	_mcl_hardness = 0.1,
})

local schem_path = mcl_villages.modpath .. "/schematics/"

mcl_villages.register_bell({ name = "belltower", mts = schem_path .. "new_villages/belltower.mts", yadjust = 1 })

mcl_villages.register_well({
	name = "well",
	mts = schem_path .. "new_villages/well.mts",
	yadjust = -1,
})

for i = 1, 6 do
	mcl_villages.register_lamp({
		name = "lamp",
		mts = schem_path .. "new_villages/lamp_" .. i .. ".mts",
		yadjust = 1,
		no_ground_turnip = true,
		no_clearance = true,
	})
end

mcl_villages.register_building({
	name = "house_big",
	mts = schem_path .. "new_villages/house_4_bed.mts",
	min_jobs = 6,
	max_jobs = 99,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "house_large",
	mts = schem_path .. "new_villages/house_3_bed.mts",
	min_jobs = 4,
	max_jobs = 99,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "house_medium",
	mts = schem_path .. "new_villages/house_2_bed.mts",
	min_jobs = 2,
	max_jobs = 99,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "house_chimney",
	mts = schem_path .. "house_chimney.mts",
	min_jobs = 2,
	max_jobs = 99,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "house_small",
	mts = schem_path .. "new_villages/house_1_bed.mts",
	min_jobs = 1,
	max_jobs = 99,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "blacksmith",
	mts = schem_path .. "new_villages/blacksmith.mts",
	num_others = 8,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "butcher",
	mts = schem_path .. "new_villages/butcher.mts",
	num_others = 8,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "farm",
	mts = schem_path .. "new_villages/farm.mts",
	num_others = 3,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "fish_farm",
	mts = schem_path .. "new_villages/fishery.mts",
	num_others = 8,
	yadjust = -2,
})

mcl_villages.register_building({
	name = "fletcher_tiny",
	group = "g:fletcher",
	mts = schem_path .. "fletcher_tiny.mts",
	num_others = 8,
	max_jobs = 6,
	yadjust = 0,
})

mcl_villages.register_building({
	name = "fletcher",
	group = "g:fletcher",
	mts = schem_path .. "new_villages/fletcher.mts",
	num_others = 8,
	min_jobs = 7,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "library",
	group = "g:library",
	mts = schem_path .. "new_villages/library.mts",
	min_jobs = 12,
	max_jobs = 99,
	num_others = 15,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "librarian",
	group = "g:library",
	mts = schem_path .. "librarian.mts",
	min_jobs = 1,
	max_jobs = 11,
	yadjust = 0,
})

mcl_villages.register_building({
	name = "map_shop",
	mts = schem_path .. "new_villages/cartographer.mts",
	num_others = 15,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "mason",
	mts = schem_path .. "new_villages/mason.mts",
	num_others = 8,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "mill",
	mts = schem_path .. "new_villages/mill.mts",
	num_others = 8,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "tannery",
	mts = schem_path .. "new_villages/leather_worker.mts",
	num_others = 8,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "tool_smith",
	mts = schem_path .. "new_villages/toolsmith.mts",
	num_others = 8,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "weapon_smith",
	mts = schem_path .. "new_villages/weaponsmith.mts",
	num_others = 8,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "chapel",
	group = "g:church",
	mts = schem_path .. "new_villages/chapel.mts",
	num_others = 8,
	min_jobs = 1,
	max_jobs = 9,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "church_european",
	group = "g:church",
	mts = schem_path .. "church_european.mts",
	num_others = 20,
	min_jobs = 8,
	max_jobs = 99,
	yadjust = 0,
})

mcl_villages.register_building({
	name = "church",
	group = "g:church",
	mts = schem_path .. "new_villages/church.mts",
	num_others = 20,
	min_jobs = 8,
	max_jobs = 99,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "farm_small",
	mts = schem_path .. "new_villages/farm_small_1.mts",
	num_others = 3,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "farm_small2",
	mts = schem_path .. "new_villages/farm_small_2.mts",
	num_others = 3,
	yadjust = 1,
})

mcl_villages.register_building({
	name = "farm_large",
	mts = schem_path .. "new_villages/farm_large_1.mts",
	num_others = 6,
	yadjust = 1,
})

for _, crop_type in pairs(mcl_villages.get_crop_types()) do
	for count = 1, 8 do
		local tile = crop_type .. "_" .. count .. ".png"

		-- PORT: the crop tiles are authoring aids (never remain in the
		-- world: plant_fields swaps them for real crops before placement),
		-- so the marker nodes are registered without the tile textures.
		core.register_node("mcl_villages:crop_" .. crop_type .. "_" .. count, {
			description = S("A place to plant @1 crops", crop_type),
			is_ground_content = false,
			groups = { handy = 1, supported_node = 1, not_in_creative_inventory = 1 },
			paramtype = "light",
			sunlight_propagates = true,
			drawtype = "airlike",
			_mcl_hardness = 0.1,
		})
	end
end

mcl_villages.register_crop({
	type = "grain",
	node = "mcl_farming:wheat_1",
	biomes = {
		acacia = 10,
		bamboo = 10,
		desert = 10,
		jungle = 10,
		plains = 10,
		savanna = 10,
		spruce = 10,
	},
})

mcl_villages.register_crop({
	type = "root",
	node = "mcl_farming:carrot_1",
	biomes = {
		acacia = 10,
		bamboo = 6,
		desert = 10,
		jungle = 6,
		plains = 6,
		spruce = 10,
	},
})

mcl_villages.register_crop({
	type = "root",
	node = "mcl_farming:potato_1",
	biomes = {
		acacia = 6,
		bamboo = 10,
		desert = 6,
		jungle = 10,
		plains = 10,
		spruce = 6,
	},
})

mcl_villages.register_crop({
	type = "root",
	node = "mcl_farming:beetroot_0",
	biomes = {
		acacia = 3,
		bamboo = 3,
		desert = 3,
		jungle = 3,
		plains = 3,
		spruce = 3,
	},
})

mcl_villages.register_crop({
	type = "gourd",
	node = "mcl_farming:melontige_1",
	biomes = {
		bamboo = 10,
		jungle = 10,
	},
})

mcl_villages.register_crop({
	type = "gourd",
	node = "mcl_farming:pumpkin_1",
	biomes = {
		acacia = 10,
		bamboo = 5,
		desert = 10,
		jungle = 5,
		plains = 10,
		spruce = 10,
	},
})

for name, def in pairs(core.registered_nodes) do
	if def.groups["flower"] and not def.groups["double_plant"]
		and name ~= "mcl_flowers:wither_rose"
		and name ~= "mcl_mangrove:propagule" then
		mcl_villages.register_crop({
			type = "flower",
			node = name,
			biomes = {
				acacia = 10,
				bamboo = 6,
				desert = 10,
				jungle = 6,
				plains = 6,
				spruce = 10,
			},
		})
	end
end
