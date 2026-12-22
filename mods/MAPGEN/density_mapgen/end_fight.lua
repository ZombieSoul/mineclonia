------------------------------------------------------------------------
-- The End fight: the exit portal podium at the centre of the main
-- island, the ten obsidian spikes with their end crystals, and the ender
-- dragon. Built on the server the first time a player is in the End
-- (as upstream's mcl_structures/end_spawn.lua did), not by the mapgen:
-- the spikes stand at Minecraft's radius of 42, which crosses mapgen
-- chunk borders, and the dragon is an entity.
--
-- The dragon's own code (mobs_mc/ender_dragon.lua) does the rest: it
-- heals from the crystals, and on its death it opens the exit portal
-- (registered_structures["end_exit_portal_open"] at get_end_portal_pos),
-- puts the egg on the podium and spawns a gateway.
------------------------------------------------------------------------

local storage = core.get_mod_storage()
local modpath = core.get_modpath(core.get_current_modname())
local exit_schem = modpath .. "/schematics/mcl_structures_end_exit_portal.mts"

local END = "end"
local SPIKE_RING = 42

-- Upstream's three exit portal structures (end_spawn.lua of the base).
-- POS is the podium's base centre.
local function clear_portal(pos)
	local p1 = vector.offset(pos, -4, 0, -4)
	local p2 = vector.offset(pos, 4, 5, 4)
	core.bulk_swap_node(core.find_nodes_in_area(p1, p2,
		{"mcl_portals:portal_end", "mcl_torches:torch_wall"}), {name = "air"})
end

local function spawn_dragon(pos, initial)
	local obj = core.add_entity(vector.offset(pos, 3, 11, 3),
		"mobs_mc:enderdragon")
	if not obj then
		core.log("error", "[end_fight] the ender dragon did not spawn")
		return
	end
	local e = obj:get_luaentity()
	e._portal_pos = pos
	e._initial = initial
	core.log("action", "[end_fight] dragon spawned at "
		.. core.pos_to_string(obj:get_pos()))
end

mcl_structures.register_structure("end_exit_portal", {
	filenames = {exit_schem},
	after_place = function(pos, _, _, blockseed)
		clear_portal(pos)
		spawn_dragon(pos, blockseed ~= -1)
	end,
})
mcl_structures.register_structure("end_exit_portal_deferred", {
	filenames = {exit_schem},
	after_place = function(pos)
		clear_portal(pos)
	end,
})
mcl_structures.register_structure("end_exit_portal_open", {
	filenames = {exit_schem},
	after_place = function(pos)
		core.fix_light(vector.offset(pos, -16, -16, -16),
			vector.offset(pos, 16, 16, 16))
	end,
})

local function get_portal_pos()
	local s = storage:get_string("end_portal_pos")
	return s ~= "" and core.string_to_pos(s) or nil
end
mcl_biome_dispatch.get_end_portal_pos = get_portal_pos

-- The highest end stone in the column, or nil over the void.
local function surface_at(x, z)
	for y = mcl_vars.mg_end_min + 160, mcl_vars.mg_end_min, -1 do
		if core.get_node(vector.new(x, y, z)).name == "mcl_end:end_stone" then
			return y
		end
	end
	return nil
end

-- Minecraft's spike layout: ten spikes on a ring of radius 42, sizes 0-9
-- shuffled from the seed; size N is 2 + N/3 wide and 3N taller than the
-- smallest. The two smallest are caged in iron bars. Heights here are
-- above the local ground, since this island is lower than Minecraft's.
local function spike_layout()
	local pr = PcgRandom(tonumber(core.get_mapgen_setting("seed")) or 0)
	local sizes = {}
	for i = 0, 9 do
		sizes[i + 1] = i
	end
	for i = #sizes, 2, -1 do
		local j = pr:next(1, i)
		sizes[i], sizes[j] = sizes[j], sizes[i]
	end
	local spikes = {}
	for i = 0, 9 do
		local a = 2 * (-math.pi + math.pi / 10 * i)
		local size = sizes[i + 1]
		spikes[#spikes + 1] = {
			x = math.floor(SPIKE_RING * math.cos(a)),
			z = math.floor(SPIKE_RING * math.sin(a)),
			radius = 2 + math.floor(size / 3),
			height = 16 + 3 * size,
			caged = size == 1 or size == 2,
		}
	end
	return spikes
end

local function build_spike(sp)
	local base = surface_at(sp.x, sp.z)
	if not base then
		core.log("warning", ("[end_fight] no ground for the spike at (%d,%d)")
			:format(sp.x, sp.z))
		return nil
	end
	local top = base + sp.height
	local r = sp.radius
	local obsidian = {}
	for y = base - 10, top do
		for dz = -r, r do
			for dx = -r, r do
				if dx * dx + dz * dz <= r * r + 1 then
					obsidian[#obsidian + 1] = vector.new(sp.x + dx, y, sp.z + dz)
				end
			end
		end
	end
	core.bulk_set_node(obsidian, {name = "mcl_core:obsidian"})
	local crystal_base = vector.new(sp.x, top + 1, sp.z)
	core.set_node(crystal_base, {name = "mcl_core:bedrock"})
	core.set_node(vector.offset(crystal_base, 0, 1, 0), {name = "mcl_fire:eternal_fire"})
	if sp.caged then
		local bars = {}
		for y = top + 1, top + 4 do
			for dz = -2, 2 do
				for dx = -2, 2 do
					if math.abs(dx) == 2 or math.abs(dz) == 2 or y == top + 4 then
						bars[#bars + 1] = vector.new(sp.x + dx, y, sp.z + dz)
					end
				end
			end
		end
		core.bulk_set_node(bars, {name = "mcl_panes:bar"})
	end
	core.add_entity(vector.offset(crystal_base, 0, 1, 0), "mcl_end:crystal")
	return top
end

local function build_fight()
	local surf = surface_at(0, 0)
	if not surf then
		core.log("error", "[end_fight] no main island at (0, 0)")
		return false
	end
	for _, sp in ipairs(spike_layout()) do
		build_spike(sp)
	end
	local pos = vector.new(0, surf, 0)
	storage:set_string("end_portal_pos", core.pos_to_string(pos))
	mcl_structures.place_structure(pos,
		mcl_structures.registered_structures["end_exit_portal"],
		PcgRandom(0), 1)
	core.fix_light(vector.new(-64, surf - 20, -64), vector.new(64, surf + 60, 64))
	core.log("action", "[end_fight] built: podium at " .. core.pos_to_string(pos))
	return true
end

-- State: "" (not yet), "building", "done". Kept in mod storage, so the
-- fight is set up once per world.
local building = false
local timer = 0
core.register_globalstep(function(dtime)
	timer = timer + dtime
	if timer < 1 or building or storage:get_string("end_fight") == "done" then
		return
	end
	timer = 0
	local someone = false
	for _, player in ipairs(core.get_connected_players()) do
		if player:get_dimension() == END then
			someone = true
			break
		end
	end
	if not someone then
		return
	end
	building = true
	local p1 = vector.new(-64, mcl_vars.mg_end_min, -64)
	local p2 = vector.new(64, mcl_vars.mg_end_min + 160, 64)
	core.log("action", "[end_fight] a player is in the End: emerging the centre")
	core.emerge_area(p1, p2, function(_, _, remaining)
		if remaining > 0 then
			return
		end
		core.with_dimension(END, function()
			if build_fight() then
				storage:set_string("end_fight", "done")
			end
		end)
		building = false
	end, nil, END)
end)

-- For tests: the state and the layout.
mcl_biome_dispatch.end_fight = {
	get_portal_pos = get_portal_pos,
	spike_layout = spike_layout,
	state = function() return storage:get_string("end_fight") end,
}
