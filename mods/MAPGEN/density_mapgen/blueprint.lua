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
	local bp = {
		palette = resolve_palette(def.palette),
		layers = {},
	}
	-- First pass: find max row width across ALL layers (for padding)
	local max_cols = 0
	for _, layer in ipairs(def.layers) do
		for _, row in ipairs(layer.rows) do
			max_cols = math.max(max_cols, #row)
		end
	end
	-- Second pass: copy layers, pad all rows to max_cols with "."
	for _, layer in ipairs(def.layers) do
		local padded = {}
		for _, row in ipairs(layer.rows) do
			-- Pad short rows with skip markers so every row is the same width
			if #row < max_cols then
				row = row .. string.rep(".", max_cols - #row)
			end
			padded[#padded + 1] = row
		end
		bp.layers[#bp.layers + 1] = {
			y = layer.y,
			rows = padded,
		}
	end
	bp.width = max_cols
	bp.depth = 0
	for _, layer in ipairs(bp.layers) do
		bp.depth = math.max(bp.depth, #layer.rows)
	end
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
-- Luanti facedir: 0=north(-Z), 1=east(+X), 2=south(+Z), 3=west(-X).
-- A 90° CW world rotation maps: north→east→south→west→north, i.e.
-- 0→1→2→3→0.
local function rotate_facedir(p2, rotation)
	if rotation == 0 then return p2 end
	local steps = math.floor(rotation / 90)
	if p2 >= 20 then
		return 20 + ((p2 - 20 + steps) % 4)
	end
	return (p2 + steps) % 4
end

-- Place a blueprint at (x, ground_y, z). Centered on (x, z).
-- `bp` can be a name (string) or a blueprint table.
-- `rotation` (optional): 0, 90, 180, 270.
-- Writes both content IDs (data) and param2 (param2_data).
function blueprints.place(vm, area, data, x, ground_y, z, bp, rotation, param2_data)
	rotation = rotation or 0
	if type(bp) == "string" then
		bp = registry[bp]
	end
	if not bp then return end

	local palette = bp.palette

	for _, layer in ipairs(bp.layers) do
		local ly = ground_y + layer.y
		local rows = rotation ~= 0 and rotate_rows(layer.rows, rotation)
			or layer.rows

		-- Compute the ACTUAL dimensions of the (possibly rotated) grid.
		-- All rows are pre-padded to equal length at registration time.
		local nrows = #rows
		local ncols = #rows[1]
		local half_w = math.floor(ncols / 2)
		local half_d = math.floor(nrows / 2)

		for rz, row in ipairs(rows) do
			local world_z = z - half_d + (rz - 1)
			for rx = 1, #row do
				local char = row:sub(rx, rx)
				local entry = palette[char]
				if entry ~= nil then
					local world_x = x - half_w + (rx - 1)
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
