-- tools.lua
-- Tool implementations. Each is function(params) -> JSON-serializable result.
-- PNG results are { image = <base64 png string>, mime = "image/png", width=, height= }.
--
-- The module is GAME-AGNOSTIC: when the `mcl_levelgen` global is present (Mineclonia
-- with levelgen enabled) it uses the levelgen design tables; otherwise it falls back
-- to engine `core.registered_*` tables. This lets the same mod run under dimtest
-- and mineclonia unchanged.

local modpath = core.get_modpath(core.get_current_modname())
local palette = dofile(modpath .. "/palette.lua")

local M = {}

-- Capture store is injected by init.lua after capture.lua has inited, so tools.lua
-- reads it lazily through this upvalue setter.
local capture_store_ref = nil
function M._set_capture_store(store) capture_store_ref = store end

-- ============================================================================
-- Helpers
-- ============================================================================

local function vec(p) return { x = p.x, y = p.y, z = p.z } end

-- Base64 encode a string. Luanti ships Lua 5.1.4 which has NO bitwise operators
-- (no >>, &, <<, |). Use arithmetic div/mod instead. Correctness: each input
-- group of 3 bytes -> 4 output chars; padding "=" for partial trailing groups.
local b64_chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

-- Bit masks via arithmetic (Lua 5.1 has no bitwise operators).
local function mod4(x) return x - math.floor(x / 4) * 4 end       -- x mod 4   (mask 0x3)
local function mod16(x) return x - math.floor(x / 16) * 16 end    -- x mod 16  (mask 0xF)
local function mod64(x) return x - math.floor(x / 64) * 64 end    -- x mod 64  (mask 0x3F)
local function div4(x) return math.floor(x / 4) end               -- x >> 2
local function div16(x) return math.floor(x / 16) end             -- x >> 4
local function div64(x) return math.floor(x / 64) end             -- x >> 6

local function base64(s)
	local out, i, len = {}, 1, #s
	while i <= len do
		local a = string.byte(s, i) or 0
		local b = string.byte(s, i + 1)   -- nil if past end
		local c = string.byte(s, i + 2)
		local b1 = div4(a)                          -- top 6 bits of a
		-- b2 = (low 2 bits of a) << 4 | (high 4 bits of b). If b is nil (partial
		-- final group), b2 is just the low 2 bits of a shifted up.
		local b2 = mod4(a) * 16 + (b and div16(b) or 0)
		local b3 = b and (mod16(b) * 4 + (c and div64(c) or 0)) or nil
		local b4 = c and mod64(c) or nil
		out[#out + 1] = string.sub(b64_chars, b1 + 1, b1 + 1)
		out[#out + 1] = string.sub(b64_chars, b2 + 1, b2 + 1)
		out[#out + 1] = b3 and string.sub(b64_chars, b3 + 1, b3 + 1) or "="
		out[#out + 1] = b4 and string.sub(b64_chars, b4 + 1, b4 + 1) or "="
		i = i + 3
	end
	return table.concat(out)
end

-- Build a cache of content_id -> node name. Call once per query; cheap.
local function build_name_cache()
	local seen = {}
	return function(cid)
		if cid == nil then return "ignore" end
		if seen[cid] == nil then
			seen[cid] = core.get_name_from_content_id(cid)
		end
		return seen[cid]
	end
end

-- Encode an array of {r,g,b} pixels (row-major, top-to-bottom) as a PNG base64 string.
-- Components are clamped to valid u8: a nil/non-number component (e.g. from an
-- incomplete palette entry) defaults to 255 instead of crashing string.char.
local function png_byte(v)
	if type(v) ~= "number" then return 255 end
	v = math.floor(v)
	if v < 0 then return 0 end
	if v > 255 then return 255 end
	return v
end

local function rgba_table_to_png_b64(pixels, width, height)
	local bytes = {}
	for i = 1, #pixels do
		local px = pixels[i]
		bytes[#bytes + 1] = string.char(
			png_byte(px[1]), png_byte(px[2]),
			png_byte(px[3]), px[4] == nil and 255 or png_byte(px[4]))
	end
	local png = core.encode_png(width, height, table.concat(bytes), 6)
	return base64(png)
end

-- Is mcl_levelgen present and enabled?
local function levelgen_on()
	return rawget(_G, "mcl_levelgen") ~= nil and mcl_levelgen.levelgen_enabled == true
end

-- Return the dimension tag string for an engine dim_id (0/1/2).
local function dim_tag(dim_id)
	if dim_id == 1 then return "is_nether"
	elseif dim_id == 2 then return "is_end"
	else return "is_overworld" end
end

-- ============================================================================
-- Tools — read / non-image
-- ============================================================================

function M.get_node(p)
	local pos = { x = p.x, y = p.y, z = p.z }
	-- Forward optional dim (name or id) so queries hit the correct dimension's map.
	-- Without it, the HTTP callback context defaults to overworld.
	local n = core.get_node_or_nil(pos, p.dim)
	if not n then return { name = "ignore" } end
	return { name = n.name, param1 = n.param1, param2 = n.param2 }
end

function M.get_nodes(p)
	local p1, p2 = vec(p.pos1), vec(p.pos2)
	-- Pass dim as 3rd arg so the VoxelManip binds to the right dimension's map.
	local vm = core.get_voxel_manip(p1, p2, p.dim)
	local data = vm:get_data()
	local minp, maxp = vm:get_emerged_area()
	local name_of = build_name_cache()
	local legend = {}
	local seen = {}
	for i = 1, #data do
		local cid = data[i]
		if not seen[cid] then
			seen[cid] = true
			legend[tostring(cid)] = name_of(cid)
		end
	end
	return {
		minp = minp, maxp = maxp,
		size = { x = maxp.x - minp.x + 1, y = maxp.y - minp.y + 1, z = maxp.z - minp.z + 1 },
		-- data is the raw content-id array (1-indexed). Sent as-is; the MCP side
		-- mostly wants legend + size for sampling.
		data = data,
		legend = legend,
	}
end

function M.dimension_manifest(p)
	local dims = core.get_registered_dimensions() or {}
	local out = { dimensions = {}, levelgen_enabled = levelgen_on() }

	-- Engine dimension table (id, name, env config).
	for name, info in pairs(dims) do
		local def = core.get_dimension_def(name) or {}
		out.dimensions[#out.dimensions + 1] = {
			name = name, id = info.id,
			weather = def.weather, ambient_light = def.ambient_light,
			has_skylight = def.has_skylight,
		}
	end

	-- Biomes by declared dimension scope.
	if levelgen_on() and mcl_levelgen.registered_biomes then
		out.source = "mcl_levelgen.registered_biomes"
		out.biomes = {}
		for bname, bdef in pairs(mcl_levelgen.registered_biomes) do
			local g = bdef.groups or {}
			local scope
			if g.is_nether then scope = "nether"
			elseif g.is_end then scope = "end"
			else scope = "overworld" end
			out.biomes[#out.biomes + 1] = {
				name = bname, scope = scope,
				temperature = bdef.temperature, downfall = bdef.downfall,
				feature_steps = bdef.features and #bdef.features or 0,
			}
		end
	elseif core.registered_biomes then
		out.source = "core.registered_biomes"
		out.biomes = {}
		for bname, bdef in pairs(core.registered_biomes) do
			local g = bdef._mcl_groups or {}
			local scope
			if g.is_nether then scope = "nether"
			elseif g.is_end then scope = "end"
			else scope = "overworld" end
			out.biomes[#out.biomes + 1] = {
				name = bname, scope = scope,
				heat_point = bdef.heat_point, humidity_point = bdef.humidity_point,
				y_min = bdef.y_min, y_max = bdef.y_max,
			}
		end
	end

	-- Capture store stats: how many chunks we've snapshotted per dim.
	out.captured = {}
	if capture_store_ref then
		for did, store in pairs(capture_store_ref) do
			out.captured[tostring(did)] = #store
		end
	end

	return out
end

function M.run_command(p)
	local cmd = p.command
	local def = cmd and core.registered_chatcommands[cmd]
	if not def then
		return { ok = false, error = "unknown command: " .. tostring(cmd) }
	end
	local as = p.as_name or "AgentBot"
	-- Privs are name-keyed and checked against the auth DB, so this works even
	-- for an offline name (builtin/game/misc.lua:17). Player-acting commands
	-- still need a live ObjectRef (Stage 2).
	local ok, missing = core.check_player_privs(as, def.privs)
	if not ok then
		return { ok = false, error = "missing privs: " .. table.concat(missing or {}, ", ") }
	end
	if def.mod_origin then core.set_last_run_mod(def.mod_origin) end
	local success, result = def.func(as, p.param or "")
	-- result may be nil for quiet commands
	return { ok = success == nil and true or success, result = result }
end

-- Stage 2: report a connected player's state. Returns {online=false} if not
-- connected (so the AI knows it needs to launch the agent client first).
function M.player_state(p)
	local name = p.name or "AgentBot"
	local pl = core.get_player_by_name(name)
	if not pl then return { online = false, name = name } end
	-- get_dimension exists on ObjectRef in this fork (l_object.cpp).
	local dim_ok, dim = pcall(pl.get_dimension, pl)
	local look_ok, lv = pcall(pl.get_look_vertical, pl)
	local lh_ok, lh = pcall(pl.get_look_horizontal, pl)
	local wielded = "unknown"
	local wok, w = pcall(function() return pl:get_wielded_item():get_name() end)
	if wok then wielded = w end
	return {
		online = true, name = pl:get_player_name(),
		pos = pl:get_pos(), hp = pl:get_hp(),
		dimension = dim_ok and dim or nil,
		look = { vertical = look_ok and lv or nil, horizontal = lh_ok and lh or nil },
		wielded = wielded,
	}
end

-- List connected players (so the AI can see who's online, including AgentBot).
function M.list_players()
	local out = {}
	for _, pl in ipairs(core.get_connected_players()) do
		out[#out + 1] = {
			name = pl:get_player_name(),
			pos = pl:get_pos(),
			hp = pl:get_hp(),
		}
	end
	return { players = out, count = #out }
end

function M.eval(p)
	local code = p.code
	if not code then return { ok = false, err = "no code" } end
	-- Run in the mod's environment so the AI can reach helper functions and the
	-- mcp_agent tables. This is the escape hatch for anything not pre-built.
	local fn, err = loadstring(code)
	if not fn then return { ok = false, err = err } end
	-- Provide the tool module + capture store as upvalues for exploration.
	setfenv(fn, setmetatable({
		mcp_agent = M,
		capture_store = capture_store_ref,
		core = core,
	}, { __index = _G }))
	local ok, res = pcall(fn)
	if not ok then return { ok = false, err = tostring(res) } end
	-- res may be a non-serializable value (e.g. userdata); tostring fallback.
	local serial_ok, serial = pcall(function()
		core.write_json(res)   -- throws on non-serializable
		return res
	end)
	if not serial_ok then
		return { ok = true, result = nil, note = "result not JSON-serializable: " .. tostring(res) }
	end
	return { ok = true, result = res }
end

-- ============================================================================
-- Tools — image rendering
-- ============================================================================

-- Terrain cross-section. axis = "x" or "z"; fixed = that world coordinate;
-- range is pos1..pos2 on the other two axes (one of which is Y).
-- Renders colored by node name; IGNORE -> magenta (ungenerated).
function M.terrain_slice(p)
	local axis = p.axis or "x"
	local fixed = p.fixed
	local a = vec(p.pos1)
	local b = vec(p.pos2)

	-- Determine the 2D sampling grid.
	-- For axis="x": x=fixed, vary (y, z). For axis="z": z=fixed, vary (x, y).
	local p1, p2
	if axis == "x" then
		p1 = { x = fixed, y = math.min(a.y, b.y), z = math.min(a.z, b.z) }
		p2 = { x = fixed, y = math.max(a.y, b.y), z = math.max(a.z, b.z) }
	else
		p1 = { x = math.min(a.x, b.x), y = math.min(a.y, b.y), z = fixed }
		p2 = { x = math.max(a.x, b.x), y = math.max(a.y, b.y), z = fixed }
	end

	-- Read the slab (1-node thick on the fixed axis) via voxelmanip.
	local slab1, slab2
	if axis == "x" then
		slab1 = { x = fixed, y = p1.y, z = p1.z }
		slab2 = { x = fixed, y = p2.y, z = p2.z }
	else
		slab1 = { x = p1.x, y = p1.y, z = fixed }
		slab2 = { x = p2.x, y = p2.y, z = fixed }
	end
	local vm = core.get_voxel_manip(slab1, slab2, p.dim)
	local data = vm:get_data()
	local minp, maxp = vm:get_emerged_area()
	local va = VoxelArea:new({ MinEdge = minp, MaxEdge = maxp })
	local name_of = build_name_cache()

	-- Build the 2D image. Width = horizontal extent, height = vertical extent.
	-- Render with Y increasing downward (so the image reads like a side view).
	local width, height
	if axis == "x" then
		width = maxp.z - minp.z + 1
		height = maxp.y - minp.y + 1
	else
		width = maxp.x - minp.x + 1
		height = maxp.y - minp.y + 1
	end

	local pixels = {}
	local seen_names = {}
	for hy = 1, height do
		for hx = 1, width do
			local world_y = minp.y + (hy - 1)   -- top of image = lowest Y
			local world_h
			if axis == "x" then world_h = minp.z + (hx - 1) else world_h = minp.x + (hx - 1) end
			local pos = (axis == "x")
				and { x = fixed, y = world_y, z = world_h }
				or  { x = world_h, y = world_y, z = fixed }
			local cid = data[va:index(pos.x, pos.y, pos.z)]
			local name = name_of(cid)
			seen_names[name] = true
			local c = palette.node_color(name)
			pixels[#pixels + 1] = c
		end
	end

	-- Legend of what colors mean: {node_name -> [r,g,b]}.
	local legend = {}
	for name, _ in pairs(seen_names) do
		legend[name] = palette.node_color(name)
	end

	return {
		image = rgba_table_to_png_b64(pixels, width, height),
		mime = "image/png", width = width, height = height,
		axis = axis, fixed = fixed, minp = minp, maxp = maxp,
		legend = legend,
	}
end

-- Biome map at a given Y over an xz region. Two PNGs: designed vs actual.
function M.biome_map(p)
	local p1, p2 = vec(p.pos1), vec(p.pos2)
	local y = p.y or (p1.y)
	local x_min, x_max = math.min(p1.x, p2.x), math.max(p1.x, p2.x)
	local z_min, z_max = math.min(p1.z, p2.z), math.max(p1.z, p2.z)
	local width  = x_max - x_min + 1
	local height = z_max - z_min + 1

	-- Determine the "actual biome at pos" function (handles both modes).
	local get_actual
	if rawget(_G, "mcl_biome_dispatch") and mcl_biome_dispatch.get_biome_name_nosample then
		get_actual = function(x, z)
			return mcl_biome_dispatch.get_biome_name_nosample({ x = x, y = y, z = z })
		end
	else
		-- Engine fallback: recompute biome at pos.
		get_actual = function(x, z)
			local d = core.get_biome_data({ x = x, y = y, z = z })
			if d and d.biome then return core.get_biome_name(d.biome) end
			return nil
		end
	end

	-- "Designed" is the same function in this simple version — the meaningful
	-- designed-vs-actual comparison in Mineclonia comes from comparing the
	-- design REGISTRY (dimension_manifest) against the actual samples. A true
	-- LUT-sampled "designed" image is a future enhancement; for now both use the
	-- authoritative query, and the manifest tool carries the design intent.
	local designed_pixels, actual_pixels = {}, {}
	local seen_biomes = {}
	for hz = 1, height do
		for hx = 1, width do
			local x = x_min + (hx - 1)
			local z = z_min + (hz - 1)
			local bn = get_actual(x, z) or "unknown"
			seen_biomes[bn] = true
			local c = palette.biome_color(bn)
			designed_pixels[#designed_pixels + 1] = c
			actual_pixels[#actual_pixels + 1] = c
		end
	end

	local legend = {}
	for bn, _ in pairs(seen_biomes) do
		legend[bn] = palette.biome_color(bn)
	end

	return {
		designed = rgba_table_to_png_b64(designed_pixels, width, height),
		actual   = rgba_table_to_png_b64(actual_pixels, width, height),
		mime = "image/png", width = width, height = height,
		y = y, minp = { x = x_min, y = y, z = z_min }, maxp = { x = x_max, y = y, z = z_max },
		legend = legend,
		note = "v0: designed==actual (both authoritative query). Use dimension_manifest for design intent.",
	}
end

-- Heightmap sampler over an xz region (Mineclonia levelgen only).
-- Returns a surface-Y grid + a heatmap PNG.
function M.heightmap_sample(p)
	if not levelgen_on() or not mcl_levelgen.map_index_heightmap then
		return { ok = false, error = "requires mineclonia levelgen (mcl_levelgen.map_index_heightmap)" }
	end
	local dim_id = p.dim or 0
	local dim_obj = mcl_levelgen.by_engine_id[dim_id]
	if not dim_obj then
		return { ok = false, error = "no dimension for dim_id=" .. tostring(dim_id) }
	end
	local p1, p2 = vec(p.pos1), vec(p.pos2)
	local x_min, x_max = math.min(p1.x, p2.x), math.max(p1.x, p2.x)
	local z_min, z_max = math.min(p1.z, p2.z), math.max(p1.z, p2.z)
	local width  = x_max - x_min + 1
	local height = z_max - z_min + 1

	local grid = {}
	local pixels = {}
	local y_min, y_max = math.huge, -math.huge
	for hz = 1, height do
		grid[hz] = {}
		for hx = 1, width do
			local x = x_min + (hx - 1)
			local z = z_min + (hz - 1)
			-- map_index_heightmap(dim_obj, x, z, generation_only) -> surface, motion_blocking, flags
			local surface = mcl_levelgen.map_index_heightmap(dim_obj, x, z, false)
			grid[hz][hx] = surface
			if type(surface) == "number" then
				if surface < y_min then y_min = surface end
				if surface > y_max then y_max = surface end
			end
		end
	end

	-- Render heatmap: low=blue, high=red, nil=black.
	if y_max == -math.huge then y_min, y_max = 0, 1 end
	local span = (y_max - y_min)
	if span == 0 then span = 1 end
	for hz = 1, height do
		for hx = 1, width do
			local s = grid[hz][hx]
			if s == nil then
				pixels[#pixels + 1] = { 0, 0, 0 }
			else
				local t = (s - y_min) / span
				-- blue -> green -> red
				local r, g, b
				if t < 0.5 then
					r = 0; g = math.floor(t * 2 * 255); b = math.floor((0.5 - t) * 2 * 255)
				else
					r = math.floor((t - 0.5) * 2 * 255); g = math.floor((1 - t) * 2 * 255); b = 0
				end
				pixels[#pixels + 1] = { r, g, b }
			end
		end
	end

	return {
		grid = grid,
		image = rgba_table_to_png_b64(pixels, width, height),
		mime = "image/png", width = width, height = height,
		y_min = y_min, y_max = y_max,
		dim = dim_id,
	}
end

-- Spawn-outcome snapshot for a dimension: where would a player spawn, and what
-- does the column look like (ground node, headroom, heightmap surface, y_hint)?
function M.spawn_outcome(p)
	local dim_name = p.dim_name or "overworld"
	-- Use mcl_biome_dispatch if available; otherwise best-effort.
	local spawn_pos
	if rawget(_G, "mcl_biome_dispatch") and mcl_biome_dispatch.next_respawn_position then
		local ok, res = pcall(mcl_biome_dispatch.next_respawn_position, nil, dim_name)
		spawn_pos = ok and res or nil
	end
	if not spawn_pos then
		-- Fallback: world spawn point.
		spawn_pos = core.settings:get("static_spawnpoint")
		spawn_pos = spawn_pos and core.string_to_pos(spawn_pos) or { x = 0, y = 0, z = 0 }
	end

	-- Sample the column: ground node at spawn_y, plus 2 headroom nodes above.
	-- Forward the dimension so we sample the correct dimension's map.
	local dim = p.dim_name or (dim_name == "nether" and 1) or (dim_name == "end" and 2) or 0
	local function node_at(x, y, z)
		local n = core.get_node_or_nil({ x = x, y = y, z = z }, dim)
		return n and n.name or "ignore"
	end
	local sx, sy, sz = spawn_pos.x, spawn_pos.y, spawn_pos.z
	-- Walk down to find solid ground if spawn_y isn't on solid.
	local ground_y = sy
	for dy = 0, 20 do
		local below = node_at(sx, sy - dy, sz)
		if below ~= "air" and below ~= "ignore" then ground_y = sy - dy; break end
	end
	local column = {
		ground    = node_at(sx, ground_y, sz),
		headroom1 = node_at(sx, ground_y + 1, sz),
		headroom2 = node_at(sx, ground_y + 2, sz),
	}

	-- Heightmap surface if available.
	local heightmap_surface
	if levelgen_on() and mcl_levelgen.map_index_heightmap then
		local dim_id = (dim_name == "nether") and 1 or (dim_name == "end") and 2 or 0
		local dim_obj = mcl_levelgen.by_engine_id[dim_id]
		if dim_obj then
			local s = mcl_levelgen.map_index_heightmap(dim_obj, sx, sz, false)
			heightmap_surface = s
		end
	end

	return {
		dim_name = dim_name,
		spawn_pos = spawn_pos,
		ground_y = ground_y,
		column = column,
		heightmap_surface = heightmap_surface,
		-- A note on the headroom distinction that mattered for the spawn bugs:
		-- "ignore" (ungenerated) is NOT the same as "air" and is the classic
		-- cause of "spawned in a wall that looked walkable".
		note = "headroom values of 'ignore' indicate ungenerated terrain",
	}
end

return M
