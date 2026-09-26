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
--   "nodename"         — orientation-agnostic; param2 untouched
--   {name="...", p2=N} — DIRECTIONAL: param2 always written and rotated
--                        with the blueprint (facedir by default;
--                        rot="wallmounted" for wall torches)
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
					-- string entries: param2 zeroed at placement (clean
					-- slate; schematic-authored param2 junk must not
					-- leak through)
					resolved[char] = {cid = cid, keep_p2 = false}
				end
			end
		elseif type(entry) == "table" then
			local ok, cid = pcall(core.get_content_id, entry.name)
			if not ok or cid == CONTENT_IGNORE then
				core.log("warning", "[blueprint] unknown node '"
					.. tostring(entry.name) .. "' in palette, skipping")
				resolved[char] = nil
			else
				-- p2 kept as nil for table entries WITHOUT a p2 field
				-- (non-directional tables), else the explicit value.
				resolved[char] = {cid = cid, p2 = entry.p2,
					rot = entry.rot, keep_p2 = entry.keep_p2}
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
-- Engine truth (core.dir_to_facedir): 0=south(+Z), 1=east(+X),
-- 2=north(-Z), 3=west(-X); 20+n = upside-down stairs facing n.
-- A 90° CW world rotation (as rotate_90 performs) maps a facing vector
-- (x,z)->(-z,x): north→east→south→west, i.e. 2→1→0→3 -- the facedir
-- index DECREASES by one per step.
local function rotate_facedir(p2, rotation)
	if rotation == 0 then return p2 end
	local steps = math.floor(rotation / 90)
	if p2 >= 20 then
		return 20 + ((p2 - 20 + 4 - steps) % 4)
	end
	return (p2 + 4 - steps) % 4
end

-- Rotate a wallmounted param2 using the ENGINE'S EXACT algorithm from
-- mapnode.cpp rotateAlongYAxis. wallmounted: 2=+X, 3=-X, 4=+Z, 5=-Z,
-- 0=+Y (floor), 1=-Y (ceiling). Floor/ceiling (0/1) are unchanged by
-- Y-axis rotation. Wall values rotate via the engine's lookup tables.
local wm_to_rot = {[2] = 0, [3] = 2, [4] = 1, [5] = 3}
local rot_to_wm = {[0] = 2, [1] = 4, [2] = 3, [3] = 5}
local function rotate_wallmounted(p2, rotation)
	p2 = p2 % 8
	if p2 <= 1 then return p2 end -- floor/ceiling: unchanged by Y rotation
	local oldrot = wm_to_rot[p2 - 2]
	if not oldrot then return p2 end
	-- my grid rotate_90 is CLOCKWISE; the engine's Rotation enum is
	-- ANTICLOCKWISE, so my CW steps = (4 - engine_rot) -> engine_rot = (4 - steps) % 4
	local r_engine = (4 - (math.floor((rotation or 0) / 90) % 4)) % 4
	return rot_to_wm[(oldrot - r_engine) % 4]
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
						-- Table entries are directional: param2 is always
						-- written and rotates with the blueprint (a p2=0
						-- facing still rotates -- south at rot 180 becomes
						-- north). String entries are orientation-agnostic
						-- and never touch param2.
						if param2_data then
							if entry.keep_p2 then
								-- authored param2 preserved verbatim
							elseif entry.rot == "wallmounted" then
								param2_data[idx] =
									rotate_wallmounted(entry.p2, rotation)
							elseif entry.p2 ~= nil then
								param2_data[idx] =
									rotate_facedir(entry.p2, rotation)
							else
								-- plain entry: write a clean param2 so
								-- vmanip junk cannot leak through
								param2_data[idx] = 0
							end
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
