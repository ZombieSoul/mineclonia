-- A clean density-driven End dimension that mineclonia's existing Lua
-- generators don't know about. Tests the engine's density system with
-- real mineclonia nodes (mcl_end:end_stone) — no Lua mapgen conflicts.

minetest.register_dimension("density_end", {
    mapgen = "density",
    settings = {
        mg_flags = "light",  -- only lighting; no caves/dungeons/biomes/ores/decorations
        water_level = -100,  -- no water anywhere — pure void below islands
    },
    fill_node = "mcl_end:end_stone",
    ambient_light = 8,  -- dim twilight so you can see during testing
    has_skylight = true,
    weather = "none",
    sky = {
        type = "regular",
        clouds = false,
        sky_color = {
            day_sky = "#000000", day_horizon = "#000000",
            dawn_sky = "#000000", dawn_horizon = "#000000",
            night_sky = "#000000", night_horizon = "#000000",
            indoors = "#000000",
        },
    },
    sun = { visible = false, sunrise_visible = false },
    moon = { visible = false },
    stars = { visible = true },
    -- Floating islands in void. The density starts at zero (void) everywhere
    -- and only goes positive (solid) where BOTH the noise fires AND we're in
    -- the island altitude band. The band is constructed as min of two
    -- gradients: one rising from void at Y=24 to +1 at Y=36, one falling from
    -- +1 at Y=36 to void at Y=48. min(rise, fall) = a peak at Y=36 that's
    -- positive only between 24..48. Below 24 and above 48 = void.
    density = {
        type = "min",
        -- Island noise (3D blobs)
        a = {
            type = "subtract",
            a = {
                type = "noise",
                params = {
                    offset = -0.3, scale = 1.0,
                    spread = {x = 50, y = 30, z = 50},
                    seed = 8274, octaves = 3, persist = 0.5,
                },
            },
            b = 0.0,
        },
        -- Y-band: positive only between Y=24..48, void elsewhere
        b = {
            type = "min",
            a = {
                type = "subtract",
                a = { type = "y_gradient", y_min = 24, y_max = 36, low = -1.0, high = 1.0 },
                b = 0.0,
            },
            b = {
                type = "subtract",
                a = { type = "y_gradient", y_min = 36, y_max = 48, low = 1.0, high = -1.0 },
                b = 0.0,
            },
        },
    },
})

-- No spawn handler needed: the engine's findSpawnPos already generates terrain
-- and finds a safe surface before teleporting the player. The engine's
-- getSpawnLevelAtPoint evaluates the density function to find the top of the
-- highest solid column, then findSpawnPos verifies 2 air nodes above.

minetest.log("action", "[density_end] registered density_end dimension")
