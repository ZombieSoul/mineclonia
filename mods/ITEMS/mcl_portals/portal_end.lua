local S = core.get_translator(core.get_current_modname())

mcl_portals.registered_on_beat_game = {}
function mcl_portals.register_on_beat_game(func)
	table.insert(mcl_portals.registered_on_beat_game, func)
end
-- Parameters
--local SPAWN_MIN = mcl_vars.mg_end_min+70
--local SPAWN_MAX = mcl_vars.mg_end_min+98

--local mg_name = core.get_mapgen_setting("mg_name")

local function destroy_portal(pos)
	local neighbors = {
		{ x=1, y=0, z=0 },
		{ x=-1, y=0, z=0 },
		{ x=0, y=0, z=1 },
		{ x=0, y=0, z=-1 },
	}
	for n=1, #neighbors do
		local npos = vector.add(pos, neighbors[n])
		if core.get_node(npos).name == "mcl_portals:portal_end" then
			core.remove_node(npos)
		end
	end
end

local function check_spawn_space(pos, size, y_offset)
    y_offset = y_offset or 1
    local half = math.floor(size / 2)
    local pos1 = {
        x = pos.x - half,
        y = pos.y + y_offset,
        z = pos.z - half
    }
    local pos2 = {
        x = pos.x + half - (size % 2 == 0 and 1 or 0),
        y = pos.y + y_offset + size - 1,
        z = pos.z + half - (size % 2 == 0 and 1 or 0)
    }
    local air_nodes = core.find_nodes_in_area(pos1, pos2, {"air"})
    local required_air = size * size * size
    return #air_nodes == required_air
end

local function find_valid_spawn(target, attempts)
	local minp, maxp = vector.subtract(target,8), vector.add(target,8)
	core.load_area(minp, maxp)
	attempts = attempts or 1
	if attempts > 10 then
		return mcl_spawn.get_world_spawn_pos(nil)
	end
	local nn = core.find_nodes_in_area_under_air(minp,maxp,{"group:solid"})
	if #nn > 0 then
		for _, n in pairs(nn) do
			if check_spawn_space(n, 2) then
				return vector.offset(n,-0.5,1,-0.5)
			end
		end
		return find_valid_spawn(vector.add(target,attempts), attempts + 1)
	else
		return find_valid_spawn(vector.add(target,attempts), attempts + 1)
	end
end

local ep_scheme = {
	{ o={x=0, y=0, z=1}, p=1 },
	{ o={x=0, y=0, z=2}, p=1 },
	{ o={x=0, y=0, z=3}, p=1 },
	{ o={x=1, y=0, z=4}, p=2 },
	{ o={x=2, y=0, z=4}, p=2 },
	{ o={x=3, y=0, z=4}, p=2 },
	{ o={x=4, y=0, z=3}, p=3 },
	{ o={x=4, y=0, z=2}, p=3 },
	{ o={x=4, y=0, z=1}, p=3 },
	{ o={x=3, y=0, z=0}, p=0 },
	{ o={x=2, y=0, z=0}, p=0 },
	{ o={x=1, y=0, z=0}, p=0 },
}

-- End portal
core.register_node("mcl_portals:portal_end", {
	description = S("End Portal"),
	_tt_help = S("Used to construct end portals"),
	_doc_items_longdesc = S("An End portal teleports creatures and objects to the mysterious End dimension (and back!)."),
	_doc_items_usagehelp = S("Hop into the portal to teleport. Entering an End portal in the Overworld teleports you to a fixed position in the End dimension and creates a 5×5 obsidian platform at your destination. End portals in the End will lead back to your spawn point in the Overworld."),
	tiles = {
		{
			name = "mcl_portals_end_portal.png",
			animation = {
				type = "vertical_frames",
				aspect_w = 16,
				aspect_h = 16,
				length = 1.0,
			},
		},
		{
			name = "mcl_portals_end_portal.png",
			animation = {
				type = "vertical_frames",
				aspect_w = 16,
				aspect_h = 16,
				length = 6.0,
			},
		},
		"blank.png",
	},
	drawtype = "nodebox",
	paramtype = "light",
	sunlight_propagates = true,
	use_texture_alpha = "clip",
	walkable = false,
	diggable = false,
	buildable_to = false,
	is_ground_content = false,
	drop = "",
	light_source = core.LIGHT_MAX,
	post_effect_color = {a = 192, r = 0, g = 0, b = 0},
	after_destruct = destroy_portal,
	-- This prevents “falling through”
	collision_box = {
		type = "fixed",
		fixed = {
			{-0.5, -0.5, -0.5, 0.5, -7/16, 0.5},
		},
	},
	node_box = {
		type = "fixed",
		fixed = {
			{-0.5, -0.5, -0.5, 0.5, 4/16, 0.5},
		},
	},
	groups = {portal=1, not_in_creative_inventory = 1, disable_jump = 1, unmovable_by_piston = 1},

	_mcl_hardness = -1,
	_mcl_blast_resistance = 3600000,
})

-- Check if pos is part of a valid end portal frame, filled with eyes of ender.
local function check_end_portal_frame(pos)
	for i = 1, 12 do
		local pos0 = vector.subtract(pos, ep_scheme[i].o)
		local portal = true
		for j = 1, 12 do
			local p = vector.add(pos0, ep_scheme[j].o)
			local node = core.get_node(p)
			if node and node.name == "mcl_portals:end_portal_frame_eye" then
				node.param2 = ep_scheme[j].p
				core.swap_node(p, node)
			else
				portal = false
				break
			end
		end
		if portal then
			return true, {x=pos0.x+1, y=pos0.y, z=pos0.z+1}
		end
	end
	return false
end

-- Generate or destroy a 3×3 end portal beginning at pos. To be used to fill an end portal framea.
-- If destroy == true, the 3×3 area is removed instead.
local function end_portal_area(pos, destroy)
	local SIZE = 3
	local name
	if destroy then
		name = "air"
	else
		name = "mcl_portals:portal_end"
	end
	local posses = {}
	for x=pos.x, pos.x+SIZE-1 do
		for z=pos.z, pos.z+SIZE-1 do
			table.insert(posses, {x=x,y=pos.y,z=z})
		end
	end
	core.bulk_set_node(posses, {name=name})
end

local function show_credits(player)
	local meta = player:get_meta()
	local completed_end = meta:get_int("completed_end")

	if completed_end == 0 and core.is_singleplayer() then
		meta:set_int("completed_end", 1)
		for _, func in ipairs(mcl_portals.registered_on_beat_game) do
			func(player)
		end
		mcl_credits.show(player)
	end
end

-- Objects on their way through an End portal (the ABM fires every 0.1 s
-- while the destination is being emerged).
local pending = {}

-- Move OBJ to TARGET in dimension DIM. Returns the object that arrived (a
-- new one for entities, see mcl_util.move_to_dimension).
local function teleport_object(obj, target, dim, original_dim)
	local new = mcl_util.move_to_dimension(obj, dim, target)
	if not new then
		core.log("warning", "[mcl_portal] End portal: could not move object to " .. dim)
		return
	end
	core.sound_play("mcl_portals_teleport", {pos=target, gain=0.05, max_hear_distance = 16, dim = dim}, true)

	if new:is_player() then
		core.log("action", "[mcl_portal] " .. new:get_player_name() .. " went through an End portal to "
			.. dim .. " " .. core.pos_to_string(vector.round(target)))
		-- Look towards the main End island
		if original_dim ~= "end" then
			new:set_look_horizontal(math.pi/2)
		-- Show credits
		else
			show_credits(new)
		end
	else
		local l = new:get_luaentity()
		if l and l.is_mob then
			l._just_portaled = 5
		end
	end
	return new
end

-- The 5x5 obsidian platform with three layers of air above it, built where
-- the End portal leads (Minecraft's rule: rebuilt on every arrival).
local function build_end_platform()
	local p = mcl_vars.mg_end_platform_pos
	local obsidian, air = {}, {}
	for x = -2, 2 do
		for z = -2, 2 do
			table.insert(obsidian, vector.offset(p, x, 0, z))
			for y = 1, 3 do
				table.insert(air, vector.offset(p, x, y, z))
			end
		end
	end
	core.with_dimension("end", function()
		core.bulk_set_node(obsidian, {name = "mcl_core:obsidian"})
		core.bulk_set_node(air, {name = "air"})
	end)
end
mcl_portals.build_end_platform = build_end_platform

-- Where an object leaving the End goes: a player to their respawn point
-- (an overworld bed; a Nether respawn anchor does not count), anything else
-- to the world spawn. Returns pos, dim, custom.
local function exit_target(obj)
	if obj:is_player() then
		return mcl_spawn.get_respawn_target(obj, {exit_portal = true})
	end
	return mcl_spawn.get_world_spawn_pos(nil), "overworld", false
end

function mcl_portals.end_teleport(obj, pos)
	if not obj or not obj:get_pos() or pending[obj] then return end
	local dim = obj:get_dimension()

	if dim == "end" then
		-- End portal in the End: back to the respawn point or world spawn.
		local target, tdim, custom = exit_target(obj)
		pending[obj] = true
		-- The world spawn may not be generated yet: emerge the column
		-- around it and search again afterwards.
		local dy = custom and 8 or 64
		mcl_biome_dispatch.teleport_with_emerge(obj,
			vector.offset(target, -8, -dy, -8), vector.offset(target, 8, dy, 8),
			S("Leaving the End"), function(obj)
				pending[obj] = nil
				if not custom then
					target = mcl_spawn.get_world_spawn_pos(nil)
					if not obj:is_player() then
						target = core.with_dimension(tdim, find_valid_spawn, target)
					end
				end
				teleport_object(obj, target, tdim, dim)
			end, nil, tdim)
	else
		-- End portal in any other dimension: to the obsidian platform in
		-- the End.
		local platform = mcl_vars.mg_end_platform_pos
		pending[obj] = true
		mcl_biome_dispatch.teleport_with_emerge(obj,
			vector.subtract(platform, 8), vector.add(platform, 8),
			S("Entering the End"), function(obj)
				pending[obj] = nil
				build_end_platform()
				local new = teleport_object(obj, vector.offset(platform, 0, 0.5, 0), "end", dim)
				if new and new:is_player() then
					awards.unlock(new:get_player_name(), "mcl:enterEndPortal")
				end
			end, nil, "end")
	end
end

local function end_portal_teleport_1 (obj)
	local lua_entity = obj:get_luaentity()
	if obj:is_player() or lua_entity then
		local objpos = obj:get_pos()
		if objpos == nil then
			return
		end

		-- Check if object is actually in portal.
		objpos.y = math.ceil(objpos.y)
		if core.get_node(objpos).name ~= "mcl_portals:portal_end" then
			return
		end

		if obj:is_player() and mcl_player.players[obj].attached == true then --luacheck: ignore 542 (empty if branch)
			-- do nothing if player is attached to something in portal
		else
			mcl_portals.end_teleport(obj, objpos)
		end
	end
end

function mcl_portals.end_portal_teleport(pos)
	for obj in core.objects_inside_radius(pos, 1) do
		if mcl_portals.object_teleport_allowed (obj) then
			end_portal_teleport_1 (obj)
		end
	end
end

core.register_abm({
	label = "End portal teleportation",
	nodenames = {"mcl_portals:portal_end"},
	interval = 0.1,
	chance = 1,
	action = mcl_portals.end_portal_teleport,
})

local function maybe_activate_end_portal (pos, nosound)
	local ok, ppos = check_end_portal_frame(pos)
	if ok then
		-- Epic 'portal open' sound effect that can be heard everywhere
		if not nosound then
			core.sound_play("mcl_portals_open_end_portal", {gain=0.8}, true)
		end
		end_portal_area(ppos)
	end
end

mcl_portals.maybe_activate_end_portal = maybe_activate_end_portal

local function after_place_node(pos, placer, itemstack, pointed_thing) ---@diagnostic disable-line: unused-local
	local node = core.get_node(pos)
	if node then
		node.param2 = (node.param2+2) % 4
		core.swap_node(pos, node)
		maybe_activate_end_portal (pos, false)
	end
end

core.register_node("mcl_portals:end_portal_frame", {
	description = S("End Portal Frame"),
	_tt_help = S("Used to construct end portals"),
	_doc_items_longdesc = S("End portal frames are used in the construction of End portals. Each block has a socket for an eye of ender.") .. "\n" .. S("NOTE: The End dimension is currently incomplete and might change in future versions."),
	_doc_items_usagehelp = S("To create an End portal, you need 12 end portal frames and 12 eyes of ender. The end portal frames have to be arranged around a horizontal 3×3 area with each block facing inward. Any other arrangement will fail.") .. "\n" .. S("Place an eye of ender into each block. The end portal appears in the middle after placing the final eye.") .. "\n" .. S("Once placed, an eye of ender can not be taken back."),
	groups = { creative_breakable = 1, deco_block = 1, end_portal_frame = 1, unmovable_by_piston = 1, pathfinder_partial = 2, features_cannot_replace = 1, },
	tiles = { "mcl_portals_endframe_top.png", "mcl_portals_endframe_bottom.png", "mcl_portals_endframe_side.png" },
	paramtype2 = "facedir",
	drawtype = "nodebox",
	node_box = {
		type = "fixed",
		fixed = { -0.5, -0.5, -0.5, 0.5, 5/16, 0.5 },
	},
	is_ground_content = false,
	sounds = mcl_sounds.node_sound_stone_defaults(),
	paramtype = "light",
	light_source = 1,
	drop = "",

	on_rotate = false,

	after_place_node = after_place_node,

	_mcl_blast_resistance = 36000000,
	_mcl_hardness = -1,
})

core.register_node("mcl_portals:end_portal_frame_eye", {
	description = S("End Portal Frame with Eye of Ender"),
	_tt_help = S("Used to construct end portals"),
	_doc_items_create_entry = false,
	groups = { creative_breakable = 1, deco_block = 1, comparator_signal = 15, end_portal_frame = 2, not_in_creative_inventory = 1, unmovable_by_piston = 1, pathfinder_partial = 2},
	tiles = { "mcl_portals_endframe_top.png^[lowpart:75:mcl_portals_endframe_eye.png", "mcl_portals_endframe_bottom.png", "mcl_portals_endframe_eye.png^mcl_portals_endframe_side.png" },
	paramtype2 = "facedir",
	drawtype = "nodebox",
	_mcl_baseitem = "mcl_portals:end_portal_frame",
	drop = "",
	node_box = {
		type = "fixed",
		fixed = {
			{ -0.5, -0.5, -0.5, 0.5, 5/16, 0.5 }, -- Frame
			{ -4/16, 5/16, -4/16, 4/16, 0.5, 4/16 }, -- Eye
		},
	},
	is_ground_content = false,
	sounds = mcl_sounds.node_sound_stone_defaults(),
	paramtype = "light",
	light_source = 1,
	on_destruct = function(pos)
		local ok, ppos = check_end_portal_frame(pos)
		if ok then
			end_portal_area(ppos, true)
		end
	end,

	on_rotate = false,

	after_place_node = after_place_node,

	_mcl_blast_resistance = 36000000,
	_mcl_hardness = -1,
})

doc.add_entry_alias("nodes", "mcl_portals:end_portal_frame", "nodes", "mcl_portals:end_portal_frame_eye")


--[[ ITEM OVERRIDES ]]

-- Portal opener
local old_on_place = core.registered_items["mcl_end:ender_eye"].on_place
core.override_item("mcl_end:ender_eye", {
	on_place = function(itemstack, user, pointed_thing)

		local rc = mcl_util.call_on_rightclick(itemstack, user, pointed_thing)
		if rc then return rc end

		local node = core.get_node(pointed_thing.under)
		-- Place eye of ender into end portal frame
		if pointed_thing.under and node.name == "mcl_portals:end_portal_frame" then
			local protname = user:get_player_name()
			if core.is_protected(pointed_thing.under, protname) then
				core.record_protection_violation(pointed_thing.under, protname)
				return itemstack
			end
			core.set_node(pointed_thing.under, { name = "mcl_portals:end_portal_frame_eye", param2 = node.param2 })
			doc.mark_entry_as_revealed(user:get_player_name(), "nodes", "mcl_portals:end_portal_frame")
			core.sound_play(
				"mcl_portals_place_frame_eye_"..math.random(1,3),
				{pos = pointed_thing.under, gain = 0.5, max_hear_distance = 16}, true)
			if not core.is_creative_enabled(user:get_player_name()) then
				itemstack:take_item() -- 1 use
			end

			local ok, ppos = check_end_portal_frame(pointed_thing.under)
			if ok then
				-- Epic 'portal open' sound effect that can be heard everywhere
				core.sound_play("mcl_portals_open_end_portal", {gain=0.8}, true)
				end_portal_area(ppos)
				doc.mark_entry_as_revealed(user:get_player_name(), "nodes", "mcl_portals:portal_end")
			end
		elseif old_on_place then
			return old_on_place(itemstack, user, pointed_thing)
		end
		return itemstack
	end,
})
