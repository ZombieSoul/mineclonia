-- tree_mask.lua — which cells a tree schematic fills, as offsets from the
-- position it is placed at.
--
-- Stateless: mapgen.lua (the mapgen Lua state) loads it for placing trees,
-- and mcp_server/validate_tree_mask.sh checks it against the engine's own
-- placement (the server state).
--
-- tree_mask(schem, rot) returns { {dx, dy, dz}, ... } for every node of the
-- schematic that is not air. (0, 0, 0) is the position handed to
-- core.place_schematic_on_vmanip together with the flags place_center_x and
-- place_center_z (and no place_center_y), which is how mapgen.lua places a
-- tree; rot is 0, 90, 180 or 270.
--
-- core.read_schematic hands out the nodes in the engine's order: x fastest,
-- then y (0 = the lowest layer), then z. The rotation is that of
-- Schematic::blitToVManip and the centring that of Schematic::place
-- (src/mapgen/mg_schematic.cpp).
local function tree_mask(schem, rot)
	local sx, sy, sz = schem.size.x, schem.size.y, schem.size.z
	-- The centred footprint: unturned it is sx by sz, turned sz by sx.
	local ox = math.floor((((rot == 90 or rot == 270) and sz or sx) - 1) / 2)
	local oz = math.floor((((rot == 90 or rot == 270) and sx or sz) - 1) / 2)
	local cells = {}
	for z = 0, sz - 1 do
		for y = 0, sy - 1 do
			for x = 0, sx - 1 do
				local node = schem.data[z * sx * sy + y * sx + x + 1]
				local name = type(node) == "table" and node.name or tostring(node)
				if name ~= "air" and name ~= "ignore" then
					local dx, dz
					if rot == 0 then
						dx, dz = x - ox, z - oz
					elseif rot == 180 then
						dx, dz = sx - 1 - x - ox, sz - 1 - z - oz
					elseif rot == 90 then
						dx, dz = z - ox, sx - 1 - x - oz
					else
						dx, dz = sz - 1 - z - ox, x - oz
					end
					cells[#cells + 1] = { dx, y, dz }
				end
			end
		end
	end
	return cells
end

return tree_mask
