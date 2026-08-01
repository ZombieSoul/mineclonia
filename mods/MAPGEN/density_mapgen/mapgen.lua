-- mapgen.lua: runs in the MAPGEN environment (separate Lua state).
-- Feature-placement callback: called once per chunk after terrain +
-- biome surface layering. The engine C++ pass already decided WHERE
-- features fire (deterministic, position-seeded); this callback decides
-- WHAT to place based on the biome at each hit position.

-- Schematic paths relative to mcl_core's mod directory. The .mts files
-- encode node names internally, so place_schematic_on_vmanip resolves
-- them at load time — no need to pass node names separately.
local S = {
	oak = {
		"/schematics/mcl_core_oak_v6.mts",
		"/schematics/mcl_core_oak_classic.mts",
	},
	birch = {
		"/schematics/mcl_core_birch.mts",
	},
	spruce = {
		"/schematics/mcl_core_spruce_1.mts",
		"/schematics/mcl_core_spruce_2.mts",
		"/schematics/mcl_core_spruce_3.mts",
		"/schematics/mcl_core_spruce_4.mts",
		"/schematics/mcl_core_spruce_5.mts",
	},
}

-- Map biome name → list of tree types that can grow there.
-- Empty/missing entry = no trees (desert, beach, mountains, etc).
local biome_trees = {
	forest = { "oak", "birch" },
	plains = { "oak" },
	taiga  = { "spruce" },
	snowy_tundra = { "spruce" },
}

-- place_schematic_on_vmanip needs the game root prepended to schem paths.
-- In the mapgen env, core.get_modpath is available, so use mcl_core's path.
local mcl_core_path = core.get_modpath("mcl_core")

-- Resolve a tree-type name to a concrete schematic file path, picking
-- deterministically from the list using the hit's seed.
local function pick_schematic(tree_type, seed)
	local list = S[tree_type]
	if not list or #list == 0 then
		return nil
	end
	if #list == 1 then
		return mcl_core_path .. list[1]
	end
	-- Deterministic pick so the same position always gets the same tree.
	local pr = PseudoRandom(seed % 1000000)
	return mcl_core_path .. list[pr:next(1, #list)]
end

----------------------------------------------------------------------
-- Structure placement helpers
----------------------------------------------------------------------
local c_sandstone = core.get_content_id("mcl_core:sandstone")
local c_sand = core.get_content_id("mcl_core:sand")
local c_water = core.get_content_id("mcl_core:water_source")

local function place_desert_well(vm, area, data, cx, cy, cz)
	-- A 3x3 well, 4 blocks tall, with water in the center.
	for dz = -1, 1 do
	for dx = -1, 1 do
		local fi = area:index(cx + dx, cy, cz + dz)
		if data[fi] == c_sand or data[fi] == c_sandstone then
			data[fi] = c_sandstone
		end
	end
	end
	data[area:index(cx, cy + 1, cz)] = c_water
	for dy = 1, 4 do
		for _, off in ipairs({{-1,-1},{-1,1},{1,-1},{1,1}}) do
			local pi = area:index(cx + off[1], cy + dy, cz + off[2])
			if area:containsp({x=cx+off[1], y=cy+dy, z=cz+off[2]}) then
				data[pi] = c_sandstone
			end
		end
	end
	for dz = -1, 1 do
	for dx = -1, 1 do
		if not (dx == 0 and dz == 0) then
			local ti = area:index(cx + dx, cy + 4, cz + dz)
			if area:containsp({x=cx+dx, y=cy+4, z=cz+dz}) then
				data[ti] = c_sandstone
			end
		end
	end
	end
end

----------------------------------------------------------------------
-- Unified feature placement callback: handles all feature zones.
-- This is a SINGLE function slot — all zone types must be handled here.
----------------------------------------------------------------------
core.register_on_feature_placement(function(vm, hits)
	local minp, maxp = vm:get_emerged_area()
	local area = VoxelArea:new({MinEdge = minp, MaxEdge = maxp})
	local data = vm:get_data()
	local modified = false

	for _, hit in ipairs(hits) do
		if hit.zone == "trees" then
			local pos = { x = hit.x, y = hit.y, z = hit.z }
			local bdata = core.get_biome_data(pos)
			if not bdata then goto next_hit end
			local biome_name = core.get_biome_name(bdata.biome)
			if not biome_name then goto next_hit end
			local tree_types = biome_trees[biome_name]
			if not tree_types or #tree_types == 0 then goto next_hit end

			local pr = PseudoRandom(hit.seed % 1000000)
			local tree_type = tree_types[pr:next(1, #tree_types)]
			local schem = pick_schematic(tree_type, hit.seed)
			if not schem then goto next_hit end

			core.place_schematic_on_vmanip(vm, pos, schem, "random",
				nil, false,
				{ place_center_x = true, place_center_y = false,
				  place_center_z = true })

		elseif hit.zone == "desert_well" then
			local pos = { x = hit.x, y = hit.y, z = hit.z }
			local bdata = core.get_biome_data(pos)
			if not bdata then goto next_hit end
			local biome_name = core.get_biome_name(bdata.biome)
			if biome_name ~= "desert" and biome_name ~= "beach" then
				goto next_hit
			end
			local surf_idx = area:index(hit.x, hit.y, hit.z)
			if data[surf_idx] ~= c_sand then goto next_hit end

			place_desert_well(vm, area, data, hit.x, hit.y, hit.z)
			modified = true
		end
		::next_hit::
	end

	if modified then
		vm:set_data(data)
	end
end)

-- Dungeon loot: place chests at dungeon room centers (reported via gennotify).
-- The on_generated callback runs after the C++ dungeon carver. We only place
-- the chest NODE here — the server-side ABM in init.lua fills it with loot
-- when the chunk loads (the mapgen env can't access get_meta/inventory).
local c_chest = core.get_content_id("mcl_chests:chest")
local cobble = core.get_content_id("mcl_core:cobble")

core.register_on_generated(function(minp, maxp, blockseed)
	local gennotify = core.get_mapgen_object("gennotify")
	local dungeons = gennotify and gennotify.dungeon
	if not dungeons or #dungeons == 0 then return end

	local vm, emin, emax = core.get_mapgen_object("voxelmanip")
	local area = VoxelArea:new({ MinEdge = emin, MaxEdge = emax })
	local data = vm:get_data()

	for _, room_center in ipairs(dungeons) do
		-- Place a chest on the floor at the room center.
		local cx = room_center.x
		local cy = room_center.y - 1  -- floor level
		local cz = room_center.z
		if area:containsp({x=cx, y=cy, z=cz}) and data[area:index(cx, cy, cz)] == cobble then
			local above_idx = area:index(cx, cy + 1, cz)
			if area:containsp({x=cx, y=cy+1, z=cz}) and data[above_idx] == core.CONTENT_AIR then
				data[above_idx] = c_chest
			end
		end
	end
	vm:set_data(data)
end)

core.log("action", "[density_mapgen] mapgen script loaded (trees + dungeon chests)")
