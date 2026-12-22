mcl_spawn = {}

local S = core.get_translator(core.get_current_modname())
local start_pos = mcl_biome_dispatch.get_spawn_point_2d ()

-- Find the surface Y at a given (x, z) by scanning downward from above.
-- Returns nil for water columns (so the caller can search for dry land).
local function find_surface_y(x, z, dim)
	-- Load the column first so we're not reading "ignore" (load_area reads
	-- blocks from disk; it does not generate).
	core.load_area({x=x, y=-200, z=z}, {x=x, y=200, z=z}, dim)
	for y = 200, -200, -1 do
		local node = core.get_node_or_nil({x=x, y=y, z=z}, dim)
		if not node or node.name == "ignore" then
			-- skip ungenerated
		elseif node.name == "air" then
			-- keep scanning down
		elseif core.get_item_group(node.name, "liquid") == 0
				and not (core.registered_nodes[node.name] or {}).walkable then
			-- grass, flowers, snow cover: keep scanning down
		elseif core.get_item_group(node.name, "liquid") > 0 then
			return nil -- water or lava on top: not dry land
		elseif core.get_item_group(node.name, "leaves") > 0
				or core.get_item_group(node.name, "tree") > 0 then
			return nil -- a tree top: try another column
		else
			-- Found solid ground
			local below = core.get_node_or_nil({x=x, y=y-1, z=z}, dim)
			if below and below.name == "mcl_core:water_source" then
				return nil  -- one block of ground over water = not safe
			end
			return y + 1
		end
	end
	return nil
end

-- Search outward from a point in a spiral to find dry land suitable for spawn.
local function find_spawn_pos_2d(center_x, center_z, dim, max_radius)
	for r = 0, max_radius or 64 do
		for angle = 0, 6.283, 0.3 do
			local x = math.floor(center_x + r * math.cos(angle))
			local z = math.floor(center_z + r * math.sin(angle))
			local y = find_surface_y(x, z, dim)
			if y then
				return {x = x, y = y, z = z}
			end
		end
	end
	-- Not found (nothing generated around, or all water).
	return nil
end

-- Bed spawning offsets
local node_search_list =
	{
	--[[1]]	{x =  0, y = 0, z = -1},	--
	--[[2]]	{x = -1, y = 0, z =  0},	--
	--[[3]]	{x = -1, y = 0, z =  1},	--
	--[[4]]	{x =  0, y = 0, z =  2},	-- z^ 8 4 9
	--[[5]]	{x =  1, y = 0, z =  1},	--  | 3   5
	--[[6]]	{x =  1, y = 0, z =  0},	--  | 2 * 6
	--[[7]]	{x = -1, y = 0, z = -1},	--  | 7 1 A
	--[[8]]	{x = -1, y = 0, z =  2},	--  +----->
	--[[9]]	{x =  1, y = 0, z =  2},	--	x
	--[[A]]	{x =  1, y = 0, z = -1},	--
	--[[B]]	{x =  0, y = 1, z =  0},	--
	--[[C]]	{x =  0, y = 1, z =  1},	--
	}

local function get_far_node(pos, dim)
	local node = core.get_node(pos, dim)
	if node.name ~= "ignore" then
		return node
	end
	core.with_dimension(dim, function()
		core.get_voxel_manip():read_from_map(pos, pos)
	end)
	return core.get_node(pos, dim)
end

-- Can a player named PLAYER_NAME respawn with their feet at POS in DIM?
local function good_for_respawn(pos, player_name, dim)
	local pos0 = {x = pos.x, y = pos.y - 1, z = pos.z}
	local pos1 = {x = pos.x, y = pos.y, z = pos.z}
	local pos2 = {x = pos.x, y = pos.y + 1, z = pos.z}
	local node0 = get_far_node(pos0, dim)
	local node1 = get_far_node(pos1, dim)
	local node2 = get_far_node(pos2, dim)

	local nn0, nn1, nn2 = node0.name, node1.name, node2.name
	local protected = core.with_dimension(dim, function()
		return core.is_protected(pos0, player_name or "")
			or core.is_protected(pos1, player_name or "")
			or core.is_protected(pos2, player_name or "")
	end)
	if	   core.get_item_group(nn0, "destroys_items") ~=0
		or core.get_item_group(nn1, "destroys_items") ~=0
		or core.get_item_group(nn2, "destroys_items") ~=0
		or core.get_item_group(nn0, "portal") ~=0
		or core.get_item_group(nn1, "portal") ~=0
		or core.get_item_group(nn2, "portal") ~=0
		or protected
		or (not player_name and core.get_node_light(pos1, 0.5, dim) < 8)
		or (not player_name and core.get_node_light(pos2, 0.5, dim) < 8)
		or nn0 == "ignore"
		or nn1 == "ignore"
		or nn2 == "ignore"
		   then
			return false
	end

	local def0 = core.registered_nodes[nn0]
	local def1 = core.registered_nodes[nn1]
	local def2 = core.registered_nodes[nn2]
	if not def0 or not def1 or not def2 then return false end
	return def0.walkable and (not def1.walkable) and (not def2.walkable) and
		(def1.damage_per_second or 0) <= 0 and
		(def2.damage_per_second or 0) <= 0
end

-- The world spawn is in the overworld, whatever dimension OBJ is in.
-- The world spawn: dry land found by a spiral search from the spawn point
-- (the default {0,0} may be ocean), cached in mod storage once found so
-- every respawn uses the same place. Returns nil if none is found (the
-- area is not generated yet, or all water).
local storage = core.get_mod_storage()

local function still_good(pos)
	local below = core.get_node_or_nil(vector.offset(pos, 0, -1, 0), "overworld")
	local feet = core.get_node_or_nil(pos, "overworld")
	local head = core.get_node_or_nil(vector.offset(pos, 0, 1, 0), "overworld")
	if not below or not feet or not head then
		return true -- not loaded: trust the cache
	end
	local bd = core.registered_nodes[below.name]
	return bd and bd.walkable and feet.name == "air" and head.name == "air"
end

function mcl_spawn.find_world_spawn()
	local cached = core.string_to_pos(storage:get_string("world_spawn"))
	if cached then
		core.load_area(vector.offset(cached, 0, -1, 0), vector.offset(cached, 0, 1, 0), "overworld")
		if still_good(cached) then
			return cached
		end
	end
	local pos = find_spawn_pos_2d(start_pos.x, start_pos.z, "overworld")
	if pos then
		storage:set_string("world_spawn", core.pos_to_string(pos))
	end
	return pos
end

-- The world spawn is in the overworld, whatever dimension OBJ is in. Falls
-- back to the spawn point at Y 64 when no dry land is found.
function mcl_spawn.get_world_spawn_pos (obj)
	if mcl_biome_dispatch.use_detailed_spawning_mechanics () then
		return mcl_biome_dispatch.next_respawn_position (obj), 0
	end
	return mcl_spawn.find_world_spawn()
		or {x = start_pos.x, y = 64, z = start_pos.z}, false
end

-- Dimension of the player's spawn point (bed or respawn anchor). Worlds
-- from before spawn points carried a dimension had only overworld beds.
local function spawn_dim(player)
	local dim = player:get_meta():get_string("mcl_beds:spawn_dim")
	return dim ~= "" and dim or "overworld"
end

-- Returns a spawn position of player.
-- If player is nil or not a player, a world spawn point is returned.
-- The second return value is true if returned spawn point is player-chosen,
-- false otherwise. The third is the dimension of the spawn point.
function mcl_spawn.get_bed_spawn_pos(player)
	if player and player:is_player() then
		local attr = player:get_meta():get_string("mcl_beds:spawn")
		local spawn = attr ~= "" and core.string_to_pos(attr)
		if spawn then
			return spawn, true, spawn_dim(player)
		end
	end
	return mcl_spawn.get_world_spawn_pos (player), false, "overworld"
end

-- Sets the player's spawn position to pos, in the player's dimension.
-- Set pos to nil to clear the spawn position.
-- If message is set, informs the player with a chat message when the spawn position
-- changed.
function mcl_spawn.set_spawn_pos(player, pos, message)
	local spawn_changed = false
	local meta = player:get_meta()
	if pos == nil then
		if meta:get_string("mcl_beds:spawn") ~= "" then
			spawn_changed = true
			if message then
				core.chat_send_player(player:get_player_name(), S("Respawn position cleared!"))
			end
		end
		meta:set_string("mcl_beds:spawn", "")
		meta:set_string("mcl_beds:spawn_dim", "")
	else
		local dim = player:get_dimension()
		local olddim = spawn_dim(player)
		local oldpos = core.string_to_pos(meta:get_string("mcl_beds:spawn"))
		meta:set_string("mcl_beds:spawn", core.pos_to_string(pos))
		meta:set_string("mcl_beds:spawn_dim", dim)

		-- Set player ownership on bed
		local bed_meta = core.get_meta(pos, dim)

		local bed_bottom = core.with_dimension(dim, mcl_beds.get_bed_bottom, pos)
		local bed_bottom_meta = bed_bottom and core.get_meta(bed_bottom, dim)

		if bed_meta then
			bed_meta:set_string("player", player:get_player_name())

			-- Pass in villager as arg. Shouldn't know about villagers
			if bed_bottom_meta then
				bed_bottom_meta:set_string("villager", "")
				bed_bottom_meta:set_string("infotext", "")
			end

			if oldpos and (oldpos ~= pos or olddim ~= dim) then
				local old_bed_meta = core.get_meta(oldpos, olddim)
				if old_bed_meta then
					old_bed_meta:set_string("player", "")
				end
			end
		end

		if oldpos and olddim == dim then
			-- We don't bother sending a message if the new spawn pos is basically the same
			spawn_changed = vector.distance(pos, oldpos) > 0.1
		else
			-- If it wasn't set and now it will be set, it means it is changed
			spawn_changed = true
		end
		if spawn_changed and message then
			core.chat_send_player(player:get_player_name(), S("New respawn position set!"))
		end
	end
	return spawn_changed
end

-- A free spot around the bed or anchor at POS in DIM, or nil.
local function spot_near(pos, dim, player_name)
	local dir = core.facedir_to_dir(core.get_node(pos, dim).param2)
	local offset
	for _, o in ipairs(node_search_list) do
		if dir.z == -1 then
			offset = {x =  o.x, y = o.y,  z =  o.z}
		elseif dir.z == 1 then
			offset = {x = -o.x, y = o.y,  z = -o.z}
		elseif dir.x == -1 then
			offset = {x =  o.z, y = o.y,  z = -o.x}
		else -- dir.x == 1
			offset = {x = -o.z, y = o.y,  z =  o.x}
		end
		local player_spawn_pos = vector.add(pos, offset)
		if good_for_respawn(player_spawn_pos, player_name, dim) then
			return player_spawn_pos
		end
	end
end

local function clear_spawn(player, msg)
	local meta = player:get_meta()
	meta:set_string("mcl_beds:spawn", "")
	meta:set_string("mcl_beds:spawn_dim", "")
	core.chat_send_player(player:get_player_name(), msg)
end

-- Where PLAYER respawns: pos, dim, custom. CUSTOM is true for a bed or a
-- charged respawn anchor (whose charge is used up here), false for the
-- world spawn (in the overworld).
-- OPTS.exit_portal: for the End's exit portal, which leads to an overworld
-- bed or the world spawn (an anchor's charge is not used).
function mcl_spawn.get_respawn_target(player, opts)
	opts = opts or {}
	local pos, custom, dim = mcl_spawn.get_bed_spawn_pos(player)
	if not custom then
		return pos, dim, false
	end
	if opts.exit_portal and dim ~= "overworld" then
		return mcl_spawn.get_world_spawn_pos(player), "overworld", false
	end
	local name = player:get_player_name()
	local node = get_far_node(pos, dim)
	local bgroup = core.get_item_group(node.name, "bed")
	if bgroup == 1 or bgroup == 2 then
		local spot = spot_near(pos, dim, name)
		if spot then
			return spot, dim, true
		end
		-- No free spot around the bed: world spawn, the bed stays set.
		return mcl_spawn.get_world_spawn_pos(player), "overworld", false
	end

	if node.name:match("^mcl_beds:respawn_anchor_charged_") then
		local charge_level = tonumber(node.name:sub(-1))
		if not charge_level then
			core.log("warning","could not get level of players respawn anchor, sending him back to spawn!")
			clear_spawn(player, S("Couldn't get level of your respawn anchor!"))
			return mcl_spawn.get_world_spawn_pos(player), "overworld", false
		end
		if not opts.exit_portal then
			core.set_node(pos, {name = charge_level ~= 1
				and "mcl_beds:respawn_anchor_charged_" .. (charge_level - 1)
				or "mcl_beds:respawn_anchor"}, dim)
		end
		return spot_near(pos, dim, name) or vector.offset(pos, 0, 1, 0), dim, true
	end

	-- Bed destroyed, anchor gone or empty.
	clear_spawn(player, S("Your spawn bed was missing or blocked, and you had no charged respawn anchor!"))
	return mcl_spawn.get_world_spawn_pos(player), "overworld", false
end

-- Upstream's API: pos, custom (in the spawn point's dimension).
function mcl_spawn.get_player_spawn_pos(player)
	local pos, _, custom = mcl_spawn.get_respawn_target(player)
	return pos, custom
end

function mcl_spawn.spawn(player)
	local pos, dim, custom = mcl_spawn.get_respawn_target(player)
	if custom then
		-- Bed or anchor, possibly in another dimension than the one the
		-- player died in.
		mcl_util.move_to_dimension(player, dim, pos)
		return true
	end

	-- World spawn, on dry land in the overworld.
	local ws = mcl_spawn.find_world_spawn()
	if ws then
		mcl_util.move_to_dimension(player, "overworld", ws)
		return true
	end

	-- None found: the engine finds a spawn point on the overworld map and
	-- moves a player who died elsewhere back to the overworld.
	-- The engine finds a spawn position but sometimes players are spawned
	-- in the air. To avoid fall damage players are moved down such that
	-- they stand on top of a node. Use the player's dimension for node
	-- lookups and its min Y as the search floor.
	core.after(0, function()
		local dim = player:get_dimension()
		local y_min = 0
		if dim == "overworld" then
			y_min = mcl_vars.mg_overworld_min
		elseif dim == "nether" then
			y_min = mcl_vars.mg_nether_min
		elseif dim == "end" then
			y_min = mcl_vars.mg_end_min
		end
		local pos = vector.round(player:get_pos())
		while pos.y > y_min do
			pos.y = pos.y - 1
			core.load_area(pos, nil, dim)

			local node = core.get_node(pos, dim)
			local ndef = core.registered_nodes[node.name]
			if ndef and (ndef.walkable or ndef.liquidtype ~= "none") then
				break
			end
		end

		player:set_pos(pos:offset(0, 0.5, 0))
	end)
	return false
end

-- Respawn player at specified respawn position
core.register_on_respawnplayer(function(player) return mcl_spawn.spawn(player) end)
