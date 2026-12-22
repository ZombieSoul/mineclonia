-- mcl_levelgen_shim: provides the mcl_levelgen and mcl_biome_dispatch API
-- surface that ~30 mineclonia mods depend on, backed by the engine's
-- density-function system instead of the 61K-line Lua mapgen.
--
-- Most APIs are stubs/no-ops — they let the 30 dependent mods load without
-- errors. Real ones: the structure registry (get_structures_at,
-- locate_structure_near, get_stronghold_positions), teleport_with_emerge. The engine's density-function system handles terrain/biome/features
-- natively. The collected registrations are stored for future translation.

mcl_levelgen = rawget(_G, "mcl_levelgen") or {}
mcl_biome_dispatch = rawget(_G, "mcl_biome_dispatch") or {}

-- mcl_villages replacement: the village mod was removed, but mob AI
-- (villagers, iron golems, zombies) query a POI (point of interest) registry
-- for job sites, beds, and bells. This is a real in-memory registry for the
-- functions the AI exercises; heat/section queries stay no-ops (mob caps
-- fall back to proximity counts). Not persisted — after a restart villagers
-- re-provisionalize their sites, which the AI handles gracefully.
mcl_villages = rawget(_G, "mcl_villages") or {}

mcl_villages.registered_pois = mcl_villages.registered_pois or {}
function mcl_villages.register_poi(name, def)
	mcl_villages.registered_pois[name] = def
end

local poi_by_pos = {}   -- ["x,y,z"] = poi table (shared with poi_by_id)
local poi_by_id = {}    -- [id] = poi table
local poi_next_id = 1
local function poi_key(pos)
	return pos.x .. "," .. pos.y .. "," .. pos.z
end

-- Insert a POI at pos for logical poi name `name` (e.g. "mcl_villages:farmer",
-- "mcl_villages:bed"). Returns false when the position is already claimed.
function mcl_villages.insert_poi(pos, name)
	local key = poi_key(pos)
	if poi_by_pos[key] then
		return false
	end
	local poi = {
		id = poi_next_id,
		data = name,
		min = {x = pos.x, y = pos.y, z = pos.z},
		max = {x = pos.x, y = pos.y, z = pos.z},
	}
	poi_next_id = poi_next_id + 1
	poi_by_pos[key] = poi
	poi_by_id[poi.id] = poi
	return true
end

-- POI at pos: {id, data} or nil. Callers check .data and .id.
function mcl_villages.get_poi(pos)
	if not pos then
		return nil
	end
	local poi = poi_by_pos[poi_key(pos)]
	if not poi then
		return nil
	end
	return {id = poi.id, data = poi.data}
end

function mcl_villages.remove_poi(id)
	local poi = poi_by_id[id]
	if not poi then
		return
	end
	poi_by_id[id] = nil
	poi_by_pos[poi_key(poi.min)] = nil
end

-- Linear scan; POI counts in memory are small. Returns the nearest poi
-- table (with .min) passing optional filter(poi), or nil.
function mcl_villages.nearest_poi_in_radius(pos, radius, filter, ...)
	local best, best_d = nil, radius * radius
	for _, poi in pairs(poi_by_id) do
		if not filter or filter(poi, ...) then
			local dx = poi.min.x - pos.x
			local dy = poi.min.y - pos.y
			local dz = poi.min.z - pos.z
			local d = dx * dx + dy * dy + dz * dz
			if d <= best_d then
				best_d = d
				best = poi
			end
		end
	end
	return best
end

-- Heat/section queries: safe no-ops. get_poi_heat < 1.0 keeps zombie POI
-- targeting off; empty section lists keep iron-golem wander fallbacks on.
function mcl_villages.get_poi_heat() return 0 end
function mcl_villages.get_poi_heat_of_section() return 0 end
function mcl_villages.section_position() return {x=0, y=0, z=0} end
function mcl_villages.center_of_section() return {x=0, y=0, z=0} end
function mcl_villages.get_pois_in_section() return {} end
function mcl_villages.get_pois_in_by_nodepos() return {} end
function mcl_villages.random_poi_in() return nil end

-- The levelgen is NOT enabled — we use the engine density system.
mcl_levelgen.levelgen_enabled = false
mcl_levelgen.enable_ersatz = false

-- Storage
mcl_levelgen.registered_biomes = {}
mcl_levelgen.biome_id_to_name_map = {}
mcl_levelgen.biome_seed = 0
mcl_levelgen.dimensions_sorted = {}
mcl_levelgen.by_engine_id = {}
mcl_levelgen.by_engine_name = {}
mcl_levelgen.registered_placed_features = {}
mcl_levelgen.overworld_preset = nil
mcl_levelgen.seed = 0
mcl_levelgen.ipos3 = function(x, y, z) return {x=x, y=y, z=z} end

----------------------------------------------------------------------
-- Universal no-op function for all stub APIs that should return something
----------------------------------------------------------------------
local function noop(...) return nil end
local function noop_true(...) return true end
local function noop_false(...) return false end
local function noop_zero(...) return 0 end
local function noop_table(...) return {} end

----------------------------------------------------------------------
-- Registration APIs — collect but don't generate
----------------------------------------------------------------------

local _collected = { features = {}, configured = {}, placed = {},
	loot = {}, pools = {}, structures = {}, structure_sets = {},
	schematics = {}, notifications = {}, data_processors = {} }

function mcl_levelgen.register_feature(name, def)
	_collected.features[name] = def
end
function mcl_levelgen.register_configured_feature(name, def)
	_collected.configured[name] = def
end
function mcl_levelgen.register_placed_feature(name, def)
	_collected.placed[name] = def
	mcl_levelgen.registered_placed_features[name] = def
end
function mcl_levelgen.register_loot_table(name, table)
	_collected.loot[name] = table
end
function mcl_levelgen.register_template_pool(name, def)
	_collected.pools[name] = def
end
function mcl_levelgen.register_structure(name, def)
	_collected.structures[name] = def
end
function mcl_levelgen.register_structure_set(name, def)
	_collected.structure_sets[name] = def
end
function mcl_levelgen.register_portable_schematic(name, def)
	_collected.schematics[name] = def
end
function mcl_levelgen.register_levelgen_script(path, ...)
	-- No-op
end
function mcl_levelgen.register_data_block_processor(name, fn)
	_collected.data_processors[name] = fn
end
function mcl_levelgen.register_notification_handler(name, fn)
	_collected.notifications[name] = fn
end
function mcl_levelgen.create_entity(x, y, z, entity_name, staticdata)
	core.add_entity({x=x, y=y, z=z}, entity_name, staticdata)
end

----------------------------------------------------------------------
-- Build/placement decorators — return noop functions
----------------------------------------------------------------------

mcl_levelgen.build_in_biome = noop
mcl_levelgen.build_in_square = noop
mcl_levelgen.build_heightmap = noop
mcl_levelgen.build_count = noop
mcl_levelgen.build_rarity_filter = noop
mcl_levelgen.build_surface_water_depth_filter = noop
mcl_levelgen.build_height_range = noop
mcl_levelgen.build_count_on_every_layer = noop
mcl_levelgen.build_constant_height_offset = noop
mcl_levelgen.build_noise_based_count = noop
mcl_levelgen.uniform_height = noop
mcl_levelgen.clamped_height = noop
mcl_levelgen.biased_to_bottom_height = noop
mcl_levelgen.build_random_offset = noop
mcl_levelgen.build_random_spread_placement = noop
mcl_levelgen.build_attach_to_leaves_decoration = noop
mcl_levelgen.build_beehive_decoration = noop
mcl_levelgen.build_biome_list = noop_table
mcl_levelgen.build_dual_noise_content_provider = noop
mcl_levelgen.build_environment_scan = noop
mcl_levelgen.build_leave_vine_decoration = noop
mcl_levelgen.build_noise_content_provider = noop
mcl_levelgen.build_noise_threshold_count = noop
mcl_levelgen.build_noise_threshold_provider = noop
mcl_levelgen.build_weighted_cid_provider = noop
mcl_levelgen.build_weighted_list = noop
mcl_levelgen.buildable_to_p = noop_false
mcl_levelgen.make_normal_noise = noop

----------------------------------------------------------------------
-- Query APIs
----------------------------------------------------------------------

function mcl_levelgen.is_air(pos)
	local node = core.get_node_or_nil(pos)
	return node == nil or node.name == "air" or node.name == "ignore"
end

function mcl_levelgen.is_water_or_air(pos)
	local node = core.get_node_or_nil(pos)
	if node == nil then return true end
	local name = node.name
	return name == "air" or name == "ignore" or
		core.get_item_group(name, "water") > 0
end

function mcl_levelgen.is_air_with_dirt_below(pos)
	return false
end

function mcl_levelgen.is_air_with_grass_below(pos)
	return false
end

function mcl_levelgen.is_leaf_or_air(pos)
	local node = core.get_node_or_nil(pos)
	if node == nil then return true end
	local name = node.name
	return name == "air" or name == "ignore" or
		core.get_item_group(name, "leaves") > 0
end

function mcl_levelgen.is_cid_dirt(cid)
	return false
end

function mcl_levelgen.is_generated(pos)
	return false
end

function mcl_levelgen.is_position_walkable(pos)
	local node = core.get_node_or_nil(pos)
	if node == nil then return false end
	local def = core.registered_nodes[node.name]
	return def and def.walkable
end

function mcl_levelgen.is_position_hospitable(pos)
	return mcl_levelgen.is_position_walkable(pos)
end

function mcl_levelgen.is_levelgen_environment()
	return core.get_mod_storage == nil
end

function mcl_levelgen.is_protected_chunk(pos)
	return false
end

function mcl_levelgen.is_regeneration_possible(pos)
	return false
end

function mcl_levelgen.get_dimension(dim_id)
	return mcl_levelgen.by_engine_id[dim_id]
end

function mcl_levelgen.get_biome(pos)
	local data = core.get_biome_data(pos)
	if data then
		return mcl_levelgen.biome_id_to_name_map[data.biome]
	end
	return nil
end

function mcl_levelgen.get_biome_meta(x, y, z, dim)
	local pos = {x=x, y=y, z=z}
	local data = core.get_biome_data(pos, dim)
	if data then
		return {
			temperature = data.heat or 0,
			humidity = data.humidity or 0,
			weirdness = 0,
		}
	end
	return nil
end

function mcl_levelgen.level_to_minetest_position(x, y, z)
	return x, y, -z - 1
end

function mcl_levelgen.index_heightmap(...)
	return 0
end

------------------------------------------------------------------------
-- Structure registry. The density mapgen reports every structure it
-- places (structures_shared.lua, from the mapgen thread through an IPC
-- queue); here they go into one AreaStore per dimension, saved in mod
-- storage. Entries carry upstream's ids in `data`, so the structure
-- spawners, the achievements and the dolphins find them.
------------------------------------------------------------------------

local structures_shared = dofile(core.get_modpath("mcl_levelgen_shim")
	.. "/structures_shared.lua")
mcl_levelgen.structures_shared = structures_shared
-- Tells the awards and achievements that get_structures_at answers.
mcl_levelgen.structure_registry = true

local storage = core.get_mod_storage()
local area_stores = {}   -- dim name -> AreaStore
local by_id = {}         -- dim name -> structure id -> list of {min, max}

local function store_for(dim)
	local st = area_stores[dim]
	if not st then
		st = AreaStore()
		local saved = storage:get_string("structures_" .. dim)
		if saved ~= "" then
			st:from_string(core.decode_base64(saved))
		end
		area_stores[dim] = st
		by_id[dim] = {}
		for _, a in pairs(st:get_areas_in_area(
				vector.new(-31000, -31000, -31000),
				vector.new(31000, 31000, 31000), true, true, true)) do
			local l = by_id[dim][a.data] or {}
			by_id[dim][a.data] = l
			l[#l + 1] = {min = a.min, max = a.max}
		end
	end
	return st
end

local dirty = {}
local function add_structure(dim, id, minp, maxp)
	local st = store_for(dim)
	-- Several reports of one structure (a re-generated chunk) are kept once.
	for _, a in pairs(st:get_areas_for_pos(minp, true, true)) do
		if a.data == id and vector.equals(a.min, minp)
				and vector.equals(a.max, maxp) then
			return
		end
	end
	st:insert_area(minp, maxp, id)
	local l = by_id[dim][id] or {}
	by_id[dim][id] = l
	l[#l + 1] = {min = vector.copy(minp), max = vector.copy(maxp)}
	dirty[dim] = true
end
mcl_levelgen.add_structure = add_structure

local function save_stores()
	for dim in pairs(dirty) do
		storage:set_string("structures_" .. dim,
			core.encode_base64(area_stores[dim]:to_string()))
	end
	dirty = {}
end

local QUEUE = structures_shared.QUEUE
local taken = 0 -- slots taken; the IPC queue starts empty each run
local save_timer = 0
core.register_globalstep(function(dtime)
	local count = core.ipc_get(QUEUE .. "count") or 0
	while taken < count do
		taken = taken + 1
		local e = core.ipc_get(QUEUE .. taken)
		if not e then
			-- Slot reserved but not filled yet: try again next step.
			taken = taken - 1
			break
		end
		core.ipc_set(QUEUE .. taken, nil)
		local dim = core.get_dimension_name(e.dim)
		if dim then
			add_structure(dim, e.id, e.minp, e.maxp)
			core.log("action", ("[STRUCTURES] %s %s %s"):format(
				dim, e.id, core.pos_to_string(e.anchor)))
		end
	end
	save_timer = save_timer + dtime
	if save_timer > 5 then
		save_timer = 0
		save_stores()
	end
end)
core.register_on_shutdown(save_stores)

local function caller_dim()
	return core.get_dim_context() or "overworld"
end

-- Upstream's format: a list of {min, max, data = structure id}.
function mcl_levelgen.get_structures_at(pos, include_corners, dim)
	dim = dim or caller_dim()
	local st = store_for(dim)
	local list = {}
	for _, a in pairs(st:get_areas_for_pos(vector.round(pos),
			include_corners ~= false, true)) do
		list[#list + 1] = {min = a.min, max = a.max, data = a.data}
	end
	return list
end

-- Placed structures with id ID in DIM, as {min, max} boxes.
function mcl_levelgen.get_structures_by_id(id, dim)
	store_for(dim)
	return by_id[dim][id] or {}
end

function mcl_levelgen.conv_pos_dimension(...)
	return 0, 0, 0
end

function mcl_levelgen.convert_level_position(...)
	return 0, 0, 0
end

function mcl_levelgen.dimension_at_layer(...)
	return nil
end

function mcl_levelgen.modify_biome_groups(...)
	-- No-op: biome group modification not needed with density system
end

function mcl_levelgen.notify_generated(...)
	-- No-op
end

function mcl_levelgen.set_region_seed(...)
	-- No-op: region seeding not needed with density system
end

function mcl_levelgen.place_one_feature(...)
	-- No-op: feature placement handled by density system
end

function mcl_levelgen.place_schematic(...)
	-- No-op
end

function mcl_levelgen.request_additional_context(...)
	-- No-op
end

----------------------------------------------------------------------
-- Spatial query stubs (used by structure placement)
----------------------------------------------------------------------

mcl_levelgen.count_adjoining_non_air = noop_zero
mcl_levelgen.find_ceiling_and_floor = noop
mcl_levelgen.get_sturdy_faces = noop_table
mcl_levelgen.height_of_lowest_corner_including_center = noop_zero
mcl_levelgen.is_bottom_face_sturdy = noop_false
mcl_levelgen.is_buildable_to = noop_false
mcl_levelgen.just_one_neighboring_p = noop_false
mcl_levelgen.leaf_air_or_non_walkable_p = noop_false
mcl_levelgen.face_directions = noop_table
mcl_levelgen.face_opposites = noop_table
mcl_levelgen.face_sturdy_p = noop_false
mcl_levelgen.facedir_to_wallmounted = noop_zero
mcl_levelgen.walkable_p = noop_false
mcl_levelgen.water_or_lava_p = noop_false
mcl_levelgen.lava_p = noop_false
mcl_levelgen.scan_beneath_leaves_far = noop
mcl_levelgen.require_air = noop_false
mcl_levelgen.random_schematic_rotation = noop_zero

----------------------------------------------------------------------
-- Vmanip helpers
----------------------------------------------------------------------

function mcl_levelgen.construct_cid_list(...)
	return {}
end

function mcl_levelgen.set_block(vm, pos, content_id, param2)
	vm:set_node_at(pos, {name = core.get_name_from_content_id(content_id),
		param2 = param2 or 0})
end

function mcl_levelgen.get_block(vm, pos)
	local node = vm:get_node_at(pos)
	return core.get_content_id(node.name), node.param2 or 0
end

function mcl_levelgen.fix_lighting(vm, minp, maxp)
	-- No-op
end

----------------------------------------------------------------------
-- Placement run context
----------------------------------------------------------------------

mcl_levelgen.placement_run_minp = {x=0, y=0, z=0}
mcl_levelgen.placement_run_maxp = {x=0, y=0, z=0}
mcl_levelgen.placement_run_min_y = 0
mcl_levelgen.placement_level_min = 0
mcl_levelgen.placement_level_height = 0

----------------------------------------------------------------------
-- Jigsaw
----------------------------------------------------------------------

mcl_levelgen.jigsaw_create_start = noop
mcl_levelgen.wall_update_processor = noop

----------------------------------------------------------------------
-- RNG helpers
----------------------------------------------------------------------

local SimpleRNG = {}
SimpleRNG.__index = SimpleRNG
function SimpleRNG.new(seed)
	local self = setmetatable({}, SimpleRNG)
	self.state = seed or 0
	return self
end
function SimpleRNG:next(min, max)
	self.state = (self.state * 1103515245 + 12345) % (2^31)
	local v = self.state / (2^31)
	if min and max then
		return math.floor(v * (max - min + 1)) + min
	end
	return v
end

mcl_levelgen.xoroshiro = function(seed) return SimpleRNG.new(seed) end
mcl_levelgen.jvm_random = function(seed) return SimpleRNG.new(seed) end
mcl_levelgen.fisher_yates = function(t)
	-- In-place shuffle
	for i = #t, 2, -1 do
		local j = math.random(1, i)
		t[i], t[j] = t[j], t[i]
	end
	return t
end

mcl_levelgen.ull = function(...)
	return math.random(0, 2^53)
end
mcl_levelgen.extull = mcl_levelgen.ull
mcl_levelgen.ipos = function(...) return 0 end

----------------------------------------------------------------------
-- Initialize after mods load
----------------------------------------------------------------------

core.register_on_mods_loaded(function()
	mcl_levelgen.seed = tonumber(core.get_mapgen_setting("seed")) or 0
	mcl_levelgen.biome_seed = mcl_levelgen.seed
	for name, def in pairs(core.registered_biomes or {}) do
		mcl_levelgen.registered_biomes[name] = def
		local id = core.get_biome_id(name)
		if id then
			mcl_levelgen.biome_id_to_name_map[id] = name
		end
	end
	minetest.log("action", "[mcl_levelgen_shim] initialized with seed=" ..
		mcl_levelgen.seed)
end)

----------------------------------------------------------------------
-- mcl_biome_dispatch replacement
----------------------------------------------------------------------

function mcl_biome_dispatch.get_biome_name(pos)
	if type(pos) ~= "table" then return nil end
	local data = core.get_biome_data(pos)
	if data then
		return mcl_levelgen.biome_id_to_name_map[data.biome]
	end
	return nil
end

mcl_biome_dispatch.get_biome_name_nosample = mcl_biome_dispatch.get_biome_name

function mcl_biome_dispatch.get_sky_color(pos)
	local dim = core.get_current_dim()
	local dim_def = core.get_dimension_def(dim)
	if dim_def and dim_def.env_configured then
		return "#000000"
	end
	return "#78A7FF"
end

mcl_biome_dispatch.get_fog_color = mcl_biome_dispatch.get_sky_color

function mcl_biome_dispatch.get_sky_and_fog_colors(pos)
	local c = mcl_biome_dispatch.get_sky_color(pos)
	return c, c
end

function mcl_biome_dispatch.is_position_cold(name, pos)
	if not name then return false end
	if not pos then
		-- Some callers pass only the biome name (no pos). Infer coldness
		-- from the name itself — cold biomes have "snow"/"taiga"/"tundra".
		local lname = name:lower()
		return lname:find("snow") or lname:find("taiga") or lname:find("tundra")
			or lname:find("ice") or lname:find("frozen")
	end
	local data = core.get_biome_data(pos)
	if data and data.heat then
		return data.heat < 0.15
	end
	return false
end

function mcl_biome_dispatch.is_position_arid(name, pos)
	if not name then return false end
	if not pos then
		-- Infer aridness from biome name when no pos given.
		local lname = name:lower()
		return lname:find("desert") or lname:find("savanna") or lname:find("badlands")
			or lname:find("mesa")
	end
	local data = core.get_biome_data(pos)
	if data and data.humidity then
		return data.humidity < -0.15
	end
	return false
end

function mcl_biome_dispatch.get_temperature_in_biome(pos)
	local data = core.get_biome_data(pos)
	if data then return data.heat or 0 end
	return 0
end

-- Fuzzy biome name matcher. Returns true if the mobs_mc biome name (already
-- lowercased) plausibly corresponds to a registered biome name. Handles:
--   "savannah" -> "savanna" (spelling variant)
--   "nether" -> "nether_wastes" (prefix match)
--   "soulsandvalley" -> "soul_sand_valley" (keyword overlap)
--   "crimsonforest" -> "crimson_forest" (keyword overlap)
--   "snowyplains"/"snowytaiga" -> "snowy_tundra"/"taiga" (keyword overlap)
--   "end*" -> "end_barrens" (prefix match)
local function fuzzy_biome_match(mobs_name, reg_name)
	-- Direct prefix match: "nether" matches "nether_wastes"
	if reg_name:sub(1, #mobs_name) == mobs_name then
		return true
	end
	-- Keyword overlap: split both on underscores, check if any keyword
	-- from mobs_name (run together) appears in reg_name.
	-- "soulsandvalley" -> check if reg_name contains "soul" and "valley"
	local reg_words = {}
	for word in reg_name:gmatch("[a-z]+") do
		reg_words[word] = true
	end
	-- Try to find the mobs_name as a concatenation of reg_name words
	local combined = ""
	for word in reg_name:gmatch("[a-z]+") do
		combined = combined .. word
	end
	if combined == mobs_name then
		return true
	end
	-- Check partial keyword: "savannah" ~= "savanna" — handle common variants
	if mobs_name:gsub("ah$", "a") == reg_name or mobs_name == reg_name:gsub("a$", "ah") then
		return true
	end
	return false
end

function mcl_biome_dispatch.make_biome_test(biomes)
	-- Build a lookup set for O(1) matching. Normalizes biome names to
	-- lowercase since density_mapgen registers lowercase biome names.
	local set = {}
	for _, b in ipairs(biomes) do
		set[b:lower()] = true
	end
	return function(pos)
		local name = mcl_biome_dispatch.get_biome_name(pos)
		if not name then return false end
		return set[name:lower()] or false
	end
end

function mcl_biome_dispatch.build_biome_list(biome_names)
	-- mcl_mobs calls this at register_on_mods_loaded to build the spawner map.
	-- The runtime lookup (get_eligible_spawn_type) keys by biome NAME (string),
	-- so we return lowercase names that match what get_biome_name returns.
	-- mobs_mc uses CamelCase biome names from upstream Mineclonia (Plains,
	-- Forest, Savannah, Nether, etc.) while density_mapgen registers a simpler
	-- lowercase set (plains, forest, savanna, nether_wastes, etc.). We match
	-- by normalizing to lowercase and checking for keyword overlaps.
	local result = {}
	local registered = {}
	for name, _ in pairs(core.registered_biomes or {}) do
		registered[name:lower()] = name
	end
	for _, name in ipairs(biome_names or {}) do
		local lower = name:lower()
		if registered[lower] then
			-- Exact match (case-insensitive)
			result[#result + 1] = lower
		else
			-- Fuzzy keyword match: check if the mobs_mc biome name shares
			-- a keyword with any registered biome. This catches:
			--   Savannah -> savanna, SoulsandValley -> soul_sand_valley,
			--   SnowyTaiga -> taiga (partial), Nether -> nether_wastes,
			--   CrimsonForest -> crimson_forest, End* -> end_barrens, etc.
			for reg_name, _ in pairs(registered) do
				if fuzzy_biome_match(lower, reg_name) then
					result[#result + 1] = reg_name
					break  -- one match is enough
				end
			end
		end
	end
	return result
end

function mcl_biome_dispatch.use_detailed_spawning_mechanics()
	return false
end

function mcl_biome_dispatch.next_respawn_position(obj)
	return obj:get_pos()
end

function mcl_biome_dispatch.get_spawn_point_2d()
	return {x=0, z=0}
end

mcl_biome_dispatch.in_limbo = function(player_name) return false end
mcl_biome_dispatch.is_limbo_pos = function(pos) return false end
-- The End's exit portal podium: density_mapgen/end_fight.lua builds it
-- and replaces this.
mcl_biome_dispatch.get_end_portal_pos = function() return nil end

local function box_centre(b)
	return vector.new(math.floor((b.min.x + b.max.x) / 2),
		math.floor((b.min.y + b.max.y) / 2),
		math.floor((b.min.z + b.max.z) / 2))
end

-- Upstream's signature: (pos, structure id or list of ids, range,
-- callback(pos or nil, cb_data), cb_data, retain_p, filter). RANGE is a
-- Chebyshev distance in upstream's 16-node structure chunks. Answered
-- from the registry (built structures only), through the callback one
-- server step later, as upstream's asynchronous search does.
function mcl_biome_dispatch.locate_structure_near(pos, sids, range,
		callback, cb_data, retain_p, filter)
	if type(sids) == "string" then
		sids = {sids}
	end
	local dim = core.get_dim_context() or "overworld"
	local limit = (range or 16) * 16
	local best, best_d
	for _, sid in ipairs(sids) do
		for _, b in ipairs(mcl_levelgen.get_structures_by_id(sid, dim)) do
			local c = box_centre(b)
			local d = math.max(math.abs(c.x - pos.x), math.abs(c.z - pos.z))
			if d <= limit and (not best_d or d < best_d)
					and (not filter or filter(c, sid)) then
				best, best_d = c, d
			end
		end
	end
	core.after(0, function()
		if not retain_p or retain_p(cb_data) then
			callback(best, cb_data)
		end
	end)
end

-- The strongholds' portal rooms: upstream's ring layout from the seed
-- (structures_shared.lua), built when their chunk is generated.
function mcl_biome_dispatch.get_stronghold_positions()
	local list = {}
	for i, p in ipairs(structures_shared.stronghold_positions(
			core.get_mapgen_setting("seed"))) do
		list[i] = vector.copy(p)
	end
	return list
end

function mcl_biome_dispatch.is_slime_chunk(pos, z_arg)
	-- Called as is_slime_chunk(pos) or is_slime_chunk(x, z) by different mods.
	local x, z
	if type(pos) == "table" then
		x, z = pos.x, pos.z
	else
		x, z = pos, z_arg
	end
	x = math.floor((x or 0) / 16)
	z = math.floor((z or 0) / 16)
	local seed = tonumber(core.get_mapgen_setting("seed")) or 0
	local bxor = bit and bit.bxor or function(a, b) return a end
	local hash = bxor(bxor(x * 0x1f1f1f1f, z * 0x36363636), seed)
	return (hash % 10) == 0
end

-- Emerge [minp, maxp] in dimension DIM (the context's by default), then
-- call callback(obj, param) in DIM's context, once, if OBJ still exists.
-- The callback builds the destination and moves OBJ there (usually with
-- mcl_util.move_to_dimension). MSG, if given, is shown to a player while
-- the area is generated. Same signature as upstream's, plus DIM: the
-- dimensions no longer stack in Y, so the box alone does not name one.
function mcl_biome_dispatch.teleport_with_emerge(obj, minp, maxp, msg, callback, param, dim)
	dim = dim or core.get_current_dim()
	local hud
	if msg and obj:is_player() then
		hud = obj:hud_add({
			type = "text", position = {x = 0.5, y = 0.4},
			text = msg, number = 0xFFFFFF, alignment = {x = 0, y = 0},
			size = {x = 2, y = 2}, z_index = 100,
		})
	end
	local done = false
	core.emerge_area(minp, maxp, function(_, _, calls_remaining)
		if calls_remaining > 0 or done then
			return
		end
		done = true
		if not obj:get_pos() then
			return -- left the game or removed meanwhile
		end
		if hud then
			obj:hud_remove(hud)
		end
		if callback then
			callback(obj, param)
		end
	end, nil, dim)
end

----------------------------------------------------------------------
-- mcl_structures stub (used by mcl_portals, mcl_dungeons, etc.)
----------------------------------------------------------------------

mcl_structures = rawget(_G, "mcl_structures") or {}

-- Structure definitions are collected (not generated: the engine's zone
-- scan places structures). registered_structures is upstream's name for the
-- table; callers index it and pass the definition to place_structure.
mcl_structures._registered = mcl_structures._registered or {}
mcl_structures.registered_structures = mcl_structures._registered

function mcl_structures.register_structure(name, def)
	mcl_structures._registered[name] = def
end

function mcl_structures.register_structure_set(name, def)
	-- No-op
end

-- STRUCTURE: a name or a definition (as upstream's callers pass it).
-- Places the first schematic file of the definition, if any.
-- Upstream's signature and placement: the schematic centred on POS in x
-- and z, then def.after_place(pos, def, pr, blockseed). The callers left
-- (the dragon's exit portal, the crystals' resurrection) place symmetric
-- schematics, so the rotation stays "0".
function mcl_structures.place_structure(pos, structure, pr, blockseed)
	local def = type(structure) == "table" and structure
		or mcl_structures._registered[structure]
	if not def or not def.filenames or not def.filenames[1] then
		return false
	end
	core.place_schematic(pos, def.filenames[1], "0", def.replacements, true,
		"place_center_x,place_center_z")
	if def.after_place then
		def.after_place(pos, def, pr, blockseed)
	end
	return true
end

-- Upstream's signature: place SCHEMATIC at POS, then call
-- after_placement_callback(p1, p2, size, rotation, pr, callback_param).
function mcl_structures.place_schematic(pos, schematic, rotation, replacements,
		force_placement, flags, after_placement_callback, pr, callback_param)
	rotation = rotation or "0"
	local ok = core.place_schematic(pos, schematic, rotation, replacements,
		force_placement ~= false, flags)
	if ok == nil then
		return nil
	end
	if after_placement_callback then
		local s = core.read_schematic(schematic, {})
		local size = s and s.size or vector.zero()
		if rotation == "90" or rotation == "270" then
			size = vector.new(size.z, size.y, size.x)
		end
		local p2 = vector.offset(pos, size.x - 1, size.y - 1, size.z - 1)
		after_placement_callback(pos, p2, size, rotation, pr, callback_param)
	end
	return ok
end

-- Node constructors run on behalf of a structure (village chests, item
-- frames, furnaces...). mcl_itemframes and friends branch on the flag
-- so on_construct only initialises the inventory and spawns the entity.
-- Same semantics as upstream mcl_structures.
local is_structure_constructor = false

function mcl_structures.is_structure_constructor()
	return is_structure_constructor
end

-- Call on_construct on pos. Returns true if a constructor ran.
function mcl_structures.init_node_construct(pos)
	local node = core.get_node(pos)
	local def = core.registered_nodes[node.name]
	if def and def.on_construct then
		is_structure_constructor = true
		def.on_construct(pos)
		is_structure_constructor = false
		return true
	end
	return false
end

-- Construct every node matching `nodes` (names or group: tags) in the box.
function mcl_structures.construct_nodes(p1, p2, nodes)
	local nn = core.find_nodes_in_area(p1, p2, nodes)
	for _, p in pairs(nn) do
		mcl_structures.init_node_construct(p)
	end
	return nn
end

minetest.log("action", "[mcl_levelgen_shim] loaded")
