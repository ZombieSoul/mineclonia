-- blueprint.lua — declarative structure placement for the density mapgen.
--
-- A blueprint is a layered ASCII grid that defines a 3D structure. Each
-- layer is a Y-level, each row is a Z-line, each character is a node.
-- Characters map to node names via a palette. "." means "skip" (don't
-- touch the existing block — essential for not clobbering terrain).
--
-- This makes structures trivial to read, author, and tweak:
--
--   local hut = {
--       palette = {
--           L = "mcl_trees:tree_oak",    -- log corners
--           C = "mcl_core:cobble",        -- cobble walls
--           P = "mcl_trees:wood_oak",     -- planks
--           S = "mcl_stairs:stair_oak",   -- stairs
--           W = "mcl_panes:pane_natural", -- windows
--           [" "] = "air",
--           ["."] = nil,                  -- skip
--       },
--       layers = {
--           {y=4, rows={"..SSS..", ".SSSSS."}},
--           {y=3, rows={"LCWCWCL", "L.....L", "LCWCWCL"}},
--           {y=2, rows={"LCWCWCL", "L.....L", "LC.. .CL"}},
--           {y=0, rows={"PPPPPPP", "PPPPPPP", "PPPPPPP"}},
--       },
--   }
--   blueprints.place(vm, area, data, x, ground_y, z, hut)
--
-- Placement is CENTERED on (x, z): row 1 starts at z - floor(#rows/2),
-- column 1 starts at x - floor(row_length/2). Y offsets are relative to
-- the provided ground_y (so y=0 is AT ground level, y=1 is one above).
--
-- Rotation (0/90/180/270) transposes the grid for orientation variety.
--
-- This file exports via the global `blueprints` since the mapgen env's
-- mod loader doesn't capture return values from individual files.

local blueprints = {}
_G.blueprints = blueprints

-- Registry: name → resolved blueprint (palette chars → content IDs)
local registry = {}

-- Shared content IDs (resolved once at load time)
local CONTENT_AIR = core.CONTENT_AIR
local CONTENT_IGNORE = core.CONTENT_IGNORE

-- Resolve a palette (char → nodename or {name=, param2=}) into
-- (char → {cid=content_id, param2=number}).
-- Entries can be:
--   "nodename"         — places node with param2=0
--   {name="...", p2=N} — places node with param2=N (for stairs, beds, etc.)
--   "air"              — CONTENT_AIR
--   nil                — skip marker (don't touch existing blocks)
local function resolve_palette(palette)
	local resolved = {}
	for char, entry in pairs(palette) do
		if entry == nil then
			resolved[char] = nil  -- skip marker
		elseif type(entry) == "string" then
			if entry == "air" then
				resolved[char] = {cid = CONTENT_AIR, p2 = 0}
			else
				local ok, cid = pcall(core.get_content_id, entry)
				if not ok or cid == CONTENT_IGNORE then
					core.log("warning", "[blueprint] unknown node '"
						.. tostring(entry) .. "' in palette, skipping")
					resolved[char] = nil
				else
					resolved[char] = {cid = cid, p2 = 0}
				end
			end
		elseif type(entry) == "table" then
			local ok, cid = pcall(core.get_content_id, entry.name)
			if not ok or cid == CONTENT_IGNORE then
				core.log("warning", "[blueprint] unknown node '"
					.. tostring(entry.name) .. "' in palette, skipping")
				resolved[char] = nil
			else
				resolved[char] = {cid = cid, p2 = entry.p2 or 0}
			end
		end
	end
	return resolved
end

-- Register a blueprint by name. Pre-resolves the palette to content IDs
-- so placement doesn't do string lookups in the hot path.
function blueprints.register(name, def)
	-- Deep-ish copy the def so the caller's table isn't mutated
	local bp = {
		palette = resolve_palette(def.palette),
		layers = {},
	}
	-- Precompute dimensions from the first layer's rows
	for _, layer in ipairs(def.layers) do
		bp.layers[#bp.layers + 1] = {
			y = layer.y,
			rows = layer.rows,  -- keep as strings (don't copy)
		}
	end
	-- Compute footprint
	local max_cols = 0
	local max_rows = 0
	for _, layer in ipairs(bp.layers) do
		max_rows = math.max(max_rows, #layer.rows)
		for _, row in ipairs(layer.rows) do
			max_cols = math.max(max_cols, #row)
		end
	end
	bp.width = max_cols
	bp.depth = max_rows
	bp.height = #bp.layers
	registry[name] = bp
	return bp
end

-- Get a registered blueprint by name
function blueprints.get(name)
	return registry[name]
end

-- Rotate a 2D grid (array of strings) by 90° clockwise.
-- Returns a new array of strings.
local function rotate_90(rows)
	local nrows = #rows
	local ncols = #rows[1]
	local result = {}
	for x = 1, ncols do
		local line = {}
		for z = nrows, 1, -1 do
			line[#line + 1] = rows[z]:sub(x, x)
		end
		result[#result + 1] = table.concat(line)
	end
	return result
end

-- Rotate rows by N * 90 degrees (0, 90, 180, 270)
local function rotate_rows(rows, degrees)
	if degrees == 0 then return rows end
	local r = rows
	local steps = (degrees / 90) % 4
	for _ = 1, steps do
		r = rotate_90(r)
	end
	return r
end

-- Rotate a facedir param2 value by the same rotation as the blueprint.
-- facedir cycles 0→1→2→3 for 90° CW rotations.
local function rotate_facedir(p2, rotation)
	if rotation == 0 then return p2 end
	if p2 >= 20 then
		-- Upside-down stair: rotate the base dir, keep the +20 flag
		return 20 + ((p2 - 20 + rotation // 90) % 4)
	end
	return (p2 + rotation // 90) % 4
end

-- Place a blueprint at (x, ground_y, z). Centered on (x, z).
-- `bp` can be a name (string) or a blueprint table.
-- `rotation` (optional): 0, 90, 180, 270.
-- Writes both content IDs (data) and param2 (param2_data).
-- If param2_data is nil, only content IDs are set (param2 stays 0).
function blueprints.place(vm, area, data, x, ground_y, z, bp, rotation, param2_data)
	rotation = rotation or 0
	if type(bp) == "string" then
		bp = registry[bp]
	end
	if not bp then return end

	local palette = bp.palette
	local half_w = math.floor(bp.width / 2)
	local half_d = math.floor(bp.depth / 2)

	for _, layer in ipairs(bp.layers) do
		local ly = ground_y + layer.y
		local rows = rotation ~= 0 and rotate_rows(layer.rows, rotation)
			or layer.rows

		for rz, row in ipairs(rows) do
			local world_z = z - half_d + (rz - 1)
			if rotation % 180 ~= 0 then
				world_z = z - math.floor(#rows / 2) + (rz - 1)
			end
			local row_len = #row
			for rx = 1, row_len do
				local char = row:sub(rx, rx)
				local entry = palette[char]
				if entry ~= nil then
					local world_x = x - half_w + (rx - 1)
					if rotation % 180 ~= 0 then
						world_x = x - math.floor(row_len / 2) + (rx - 1)
					end
					if area:containsp({x=world_x, y=ly, z=world_z}) then
						local idx = area:index(world_x, ly, world_z)
						data[idx] = entry.cid
						if param2_data and entry.p2 ~= 0 then
							param2_data[idx] = rotate_facedir(entry.p2, rotation)
						end
					end
				end
			end
		end
	end
end

-- Place multiple blueprints with relative offsets. Useful for composing
-- a village or fortress from multiple pieces.
-- `placements` is an array of: {name=..., dx=..., dz=..., dy=0, rot=0}
function blueprints.place_set(vm, area, data, cx, cy, cz, placements, pr)
	for _, p in ipairs(placements) do
		local rot = p.rot
		if pr and p.rot == "random" then
			rot = ({0, 90, 180, 270})[pr:next(1, 4)]
		end
		blueprints.place(vm, area, data,
			cx + p.dx, cy + (p.dy or 0), cz + p.dz,
			p.name, rot or 0)
	end
end

return blueprints
