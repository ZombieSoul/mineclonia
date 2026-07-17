-- Dimension registration for Mineclonia: overworld, nether, end
-- Engine dimensions. Terrain generation is handled by Mineclonia's
-- own mcl_levelgen which runs in all dimensions via register_on_generated.
-- Mods can use the dim_name parameter to differentiate terrain per dimension.

minetest.log("action", "[mcl_dimensions] registering dimensions")

-- Nether
-- Stage 0 environment config: the nether is a dark enclosed dimension with a
-- uniform ambient baseline (light level 4, Minecraft's nether twilight), no
-- sun/moon/stars, no weather, and a dim fog. The engine applies these on
-- dimension entry from this declaration -- no game-side sky/weather handler.
minetest.register_dimension("nether", {
    mapgen = "singlenode",
    settings = {
        mg_flags = "",
        water_level = 31,
    },
    ambient_light = 4,
    has_skylight = false,
    weather = "none",
    sky = {
        type = "regular",
        clouds = false,
        sky_color = {
            day_sky = "#300800",
            day_horizon = "#240606",
            dawn_sky = "#240606",
            dawn_horizon = "#180404",
            night_sky = "#180404",
            night_horizon = "#100202",
            indoors = "#0a0101",
        },
        fog = { fog_distance = 24 },
    },
    sun = { visible = false, sunrise_visible = false },
    moon = { visible = false },
    stars = { visible = false },
})

-- End
-- Stage 0 environment config: the End is dark except for its own light
-- sources (no ambient floor), with no sun/moon, but a starfield, no weather,
-- and a black sky. Declared here, applied by the engine on entry.
minetest.register_dimension("end", {
    mapgen = "singlenode",
    settings = {
        mg_flags = "",
        water_level = 0,
    },
    ambient_light = 0,
    has_skylight = false,
    weather = "none",
    sky = {
        type = "regular",
        clouds = false,
        sky_color = {
            day_sky = "#000000",
            day_horizon = "#000000",
            dawn_sky = "#000000",
            dawn_horizon = "#000000",
            night_sky = "#000000",
            night_horizon = "#000000",
            indoors = "#000000",
        },
    },
    sun = { visible = false, sunrise_visible = false },
    moon = { visible = false },
    stars = { visible = true },
})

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
