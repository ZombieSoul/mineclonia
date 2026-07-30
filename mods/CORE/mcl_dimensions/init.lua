-- Dimension registration is now handled by density_mapgen mod.
-- This file remains for the dimension logging and any future per-dim
-- configuration that isn't part of the terrain declaration.

minetest.log("action", "[mcl_dimensions] dimension registration delegated to density_mapgen")

-- Log dimensions on startup
minetest.register_on_mods_loaded(function()
    minetest.after(0, function()
        local dims = minetest.get_registered_dimensions()
        local names = {}
        for name, def in pairs(dims) do
            table.insert(names, name .. " (id=" .. def.id .. ")")
        end
        minetest.log("action", "[mcl_dimensions] registered: " .. table.concat(names, ", "))
    end)
end)
