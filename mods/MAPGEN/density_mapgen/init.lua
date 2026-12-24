-- density_mapgen: registers all three dimensions using the engine's
-- density-function system. Replaces mcl_levelgen's 61K lines of Lua
-- terrain generation with ~100 lines of data declarations.

-- Mapgen aliases (needed so the density mapgen fills with real nodes)
core.register_alias("mapgen_stone", "mcl_core:stone")
core.register_alias("mapgen_water_source", "mcl_core:water_source")
core.register_alias("mapgen_river_water_source", "mclx_core:river_water_source")
core.register_alias("mapgen_lava_source", "mcl_nether:nether_lava_source")
core.register_alias("mapgen_cobble", "mcl_core:cobble")

-- CRITICAL: The overworld (dim 0) is created from map_meta.txt BEFORE any
-- mod loads. If map_meta.txt doesn't say mg_name=density, the overworld
-- gets v7 or singlenode and our density system never runs for it.
-- We must set the mapgen settings at the earliest possible point —
-- before the server creates the overworld map.
core.set_mapgen_setting("mg_name", "density", true)
core.set_mapgen_setting("biomegen_type", "density_select", true)
core.set_mapgen_setting("mapgen_limit", "31000", true)
core.set_mapgen_setting("flags", "light", true)
-- Enable dungeon gennotify so the on_generated callback can place loot chests
core.set_mapgen_setting("gennotify", "dungeon", true)

----------------------------------------------------------------------
-- Biome definitions (data, not code)
-- These use the engine's register_biome with points for density_select
-- biomegen. Surface materials drive visible biome variety.
----------------------------------------------------------------------

-- Helper: register a biome with sensible defaults
local function reg_biome(name, def)
	def.name = name
	def.dimension = def.dimension or "overworld"
	def.y_max = def.y_max or 31000
	def.y_min = def.y_min or -31000
	def.depth_top = def.depth_top or 1
	def.depth_filler = def.depth_filler or 3
	minetest.register_biome(def)
end

-- Overworld surface biomes (temperature × humidity selection)
-- Each has a DISTINCT node_top so they're visually identifiable.
reg_biome("plains", {
	node_top = "mcl_core:dirt_with_grass", node_filler = "mcl_core:dirt",
	node_stone = "mcl_core:stone",
	points = { temperature = 0.3, humidity = 0.4 },
})
reg_biome("forest", {
	node_top = "mcl_core:dirt_with_grass", node_filler = "mcl_core:dirt",
	node_stone = "mcl_core:stone",
	points = { temperature = 0.1, humidity = 0.8 },
})
reg_biome("desert", {
	node_top = "mcl_core:sand", node_filler = "mcl_core:sand",
	node_stone = "mcl_core:sandstone",
	points = { temperature = 0.8, humidity = -0.4 },
})
reg_biome("savanna", {
	node_top = "mcl_core:coarse_dirt", node_filler = "mcl_core:coarse_dirt",
	node_stone = "mcl_core:stone",
	points = { temperature = 0.5, humidity = -0.2 },
})
reg_biome("taiga", {
	node_top = "mcl_core:podzol", node_filler = "mcl_core:dirt",
	node_stone = "mcl_core:stone",
	points = { temperature = -0.3, humidity = 0.5 },
})
-- Snowy tundra: a snow-covered grass block on dirt, the ground of upstream's
-- IcePlains and ColdTaiga (mcl_biomes: node_top dirt_with_grass_snow). It
-- must not be a snow block: upstream's find_surface() takes a full block of
-- snow for a cover and builds one level lower, which set the buildings of a
-- shore village into the water (2026-12-19). The snow layer upstream puts
-- on top (node_dust) is left out. The igloo gate in mapgen.lua (the mapgen
-- Lua state) names the same node.
local snow_ground = "mcl_core:dirt_with_grass_snow"
reg_biome("snowy_tundra", {
	node_top = snow_ground, node_filler = "mcl_core:dirt",
	node_stone = "mcl_core:stone",
	points = { temperature = -0.7, humidity = 0.1 },
})
-- Beach via surface rules: gravel where the surface is underwater,
-- dry sand above the waterline.
reg_biome("beach", {
	node_stone = "mcl_core:stone",
	points = { temperature = 0.3, humidity = 0.6 },
	depth_filler = 2,
	surface_rules = {
		{ block = "mcl_core:gravel", water = "underwater", depth_max = 2 },
		{ block = "mcl_core:sand", depth_max = 2 },
	},
})
reg_biome("mountains", {
	node_top = "mcl_core:stone", node_filler = "mcl_core:stone",
	node_stone = "mcl_core:stone",
	y_min = 80,
	points = { temperature = -0.2, humidity = 0.2 },
})

-- Additional biomes for structure/mob variety
reg_biome("jungle", {
	node_top = "mcl_core:dirt_with_grass", node_filler = "mcl_core:dirt",
	node_stone = "mcl_core:stone",
	points = { temperature = 0.9, humidity = 0.9 },
})
reg_biome("swamp", {
	node_top = "mcl_core:dirt_with_grass", node_filler = "mcl_core:dirt",
	node_stone = "mcl_core:stone",
	points = { temperature = 0.5, humidity = 0.8 },
})
reg_biome("ocean", {
	node_top = "mcl_core:sand", node_filler = "mcl_core:sand",
	node_stone = "mcl_core:stone",
	points = { temperature = 0.2, humidity = 0.5 },
})
-- Mesa (badlands): the surface-rules showcase. Rules own the whole stack:
-- red sand crust on top, then elevation-banded terracotta whose edges wiggle
-- with a band noise (two rules per band: the noise-gated one paints where the
-- noise passes, the plain one catches the rest). Below y=26 no rule matches
-- and the fill sandstone shows through. depth_filler widens the stack so the
-- bands have room.
reg_biome("mesa", {
	node_stone = "mcl_core:sandstone",
	points = { temperature = 1.0, humidity = -0.8 },
	depth_filler = 24,
	surface_rules = {
		{ block = "mcl_core:redsand", depth_min = 0, depth_max = 0 },
		-- Strata are DEPTH-based (relative to the surface) so they follow
		-- the terrain regardless of regional elevation: yellow/plain crust,
		-- orange/white mid band, red/brown deep band, plain on steep faces.
		{ block = "mcl_colorblocks:hardened_clay_yellow",
		  depth_min = 1, depth_max = 3,
		  noise = { offset = 0, scale = 1, spread = {x=20, y=9, z=20},
		            seed = 999, octaves = 2, persist = 0.55 },
		  threshold = 0.1 },
		{ block = "mcl_colorblocks:hardened_clay", depth_min = 1, depth_max = 3 },
		{ block = "mcl_colorblocks:hardened_clay_orange",
		  depth_min = 4, depth_max = 8,
		  noise = { offset = 0, scale = 1, spread = {x=18, y=9, z=18},
		            seed = 777, octaves = 2, persist = 0.55 },
		  threshold = 0.15 },
		{ block = "mcl_colorblocks:hardened_clay_white", depth_min = 4, depth_max = 8 },
		{ block = "mcl_colorblocks:hardened_clay_red",
		  depth_min = 9, depth_max = 16,
		  noise = { offset = 0, scale = 1, spread = {x=22, y=9, z=22},
		            seed = 888, octaves = 2, persist = 0.55 },
		  threshold = 0.0 },
		{ block = "mcl_colorblocks:hardened_clay_brown", depth_min = 9, depth_max = 16 },
		-- Steep faces show plain terracotta regardless of band.
		{ block = "mcl_colorblocks:hardened_clay", depth_min = 1, depth_max = -1, slope = "steep" },
	},
})
reg_biome("mushroom", {
	node_top = "mcl_core:podzol", node_filler = "mcl_core:dirt",
	node_stone = "mcl_core:stone",
	points = { temperature = 0.4, humidity = 1.0 },
})

-- Deep stone biome (underground)
reg_biome("deep_stone", {
	node_top = "mcl_core:stone", node_filler = "mcl_core:stone",
	node_stone = "mcl_deepslate:deepslate",
	points = { temperature = 0.0, humidity = 0.0 },
	surface_depth = { min = 8 },
	y_max = 0,  -- overworld deep underground only; prevents leakage into nether
})

-- Nether biomes
reg_biome("nether_wastes", {
	dimension = "nether",
	node_top = "mcl_nether:netherrack", node_filler = "mcl_nether:netherrack",
	node_stone = "mcl_nether:netherrack",
	points = { temperature = 0.5, humidity = 0.0 },
})
reg_biome("soul_sand_valley", {
	dimension = "nether",
	node_top = "mcl_nether:soul_sand", node_filler = "mcl_blackstone:soul_soil",
	node_stone = "mcl_nether:netherrack",
	points = { temperature = 0.0, humidity = -0.5 },
})
reg_biome("crimson_forest", {
	dimension = "nether",
	node_top = "mcl_crimson:crimson_nylium", node_filler = "mcl_nether:netherrack",
	node_stone = "mcl_nether:netherrack",
	points = { temperature = 0.7, humidity = 0.6 },
})

-- End biomes
reg_biome("end_barrens", {
	dimension = "end",
	node_top = "mcl_end:end_stone", node_filler = "mcl_end:end_stone",
	node_stone = "mcl_end:end_stone",
	points = { temperature = 0.5, humidity = 0.5 },
})

----------------------------------------------------------------------
-- Dimension registrations
----------------------------------------------------------------------

-- Ground a village may be founded on: the generator's own list, so the
-- village zone and the generator can never disagree about a site.
local village_surfaces = { "mcl_core:dirt_with_grass", "mcl_core:podzol", "mcl_core:coarse_dirt" }
do
	local modpath = minetest.get_modpath("mcl_villages")
	if modpath then
		local ok, list = pcall(dofile, modpath .. "/surfaces.lua")
		if ok and type(list) == "table" then
			village_surfaces = list
		end
	end
end

-- Overworld: rolling hills with caves, biomes, water at sea level
minetest.register_dimension("overworld", {
	mapgen = "density",
	settings = {
		water_level = 0,
	},
	biomegen = "density_select",
	biome_axes = {
		temperature = {
			type = "noise",
			params = {
				offset = 0, scale = 1, spread = {x=200, y=200, z=200},
				seed = 4242, octaves = 4, persist = 0.5,
			},
		},
		humidity = {
			type = "noise",
			params = {
				offset = 0, scale = 1, spread = {x=250, y=250, z=250},
				seed = 9988, octaves = 4, persist = 0.5,
			},
		},
		surface_depth = "engine",
	},
	fill_node = "mcl_core:stone",
	-- Water only where open to the sea: caves under a roof stay dry, and
	-- the deepest ones hold lava (upstream's mg_lava_overworld_max).
	cave_fluid = {
		sea = "open",
		lava_level = mcl_vars.mg_lava_overworld_max,
		lava = "mcl_core:lava_source",
	},
	-- Terrain: rolling hills above sea level (Y=0), solid deep underground,
	-- with caves that only carve below the surface (depth-gated).
	--
	-- Composition: final = terrain - cave_carve
	--   terrain     = y_gradient - surface_noise   (solid below bumpy surface)
	--   cave_carve  = cave_signal * depth_gate      (only active underground)
	--   cave_signal = clamp(0.5 - abs(cave_noise), 0, 1)  (positive in tubes)
	--   depth_gate  = clamp(y_gradient ramp, 0, 4)  (0 near surface, 4 deep)
	--
	-- Key insight: to carve air, cave_carve must push terrain density BELOW 0.
	-- Terrain density underground is ~0.4-1.0, so cave_carve must reach at
	-- least ~1.0. With cave_signal max 0.5 and depth_gate max 4.0, the max
	-- carve is 2.0 — well above terrain density, guaranteeing air pockets.
	-- The depth gate ramps from 0 at Y=8 (surface protected) to 4 at Y=-20.
	feature_zones = {
		-- Trees are DECORATIONS: many per chunk, per-column probability.
		-- min_spacing=5 enforces a minimum 5-block gap between tree trunks,
		-- cross-chunk-safe via a deterministic grid check in the C++ engine.
		-- This prevents trees from overlapping across chunk boundaries.
		{
			name = "trees",
			where = { type = "constant", value = 1.0 },
			probability = 0.04,        -- per-column: ~256 candidates/chunk
			min_spacing = 5,           -- engine enforces ≥5 blocks between trunks
			-- The ground of the biomes that carry trees (biome_trees in
			-- mapgen.lua), and never under water: without these two gates the
			-- scan offered lake floors and shore lines too, and trees stood in
			-- the water (2026-12-19).
			surface_nodes = { "mcl_core:dirt_with_grass", "mcl_core:podzol",
				snow_ground, "mcl_core:coarse_dirt" },
			no_water_above = true,
			-- per_chunk defaults to false
		},
		-- Everything below is a STRUCTURE: per_chunk = true, at most ONE per chunk.
		{
			name = "desert_well",
			where = { type = "constant", value = 1.0 },
			biomes = { "desert" },
			surface_nodes = { "mcl_core:sand" },
			per_chunk = true,
			probability = 0.05,        -- ~5% of desert chunks get a well
		},
		{
			name = "desert_temple",
			where = { type = "constant", value = 1.0 },
			biomes = { "desert" },
			surface_nodes = { "mcl_core:sand" },
			per_chunk = true,
			chunk_grid_spacing = 7,    -- MC spacing=32 chunks / ~5 = 7 mapgen chunks
			probability = 0.6,         -- 60% of grid-eligible chunks → ~1 per 80 chunks
		},
		{
			name = "ruined_portal",
			where = { type = "constant", value = 1.0 },
			per_chunk = true,
			chunk_grid_spacing = 8,    -- MC spacing=40
			probability = 0.7,
		},
		{
			name = "igloo",
			where = { type = "constant", value = 1.0 },
			surface_nodes = { snow_ground },
			per_chunk = true,
			chunk_grid_spacing = 7,    -- MC spacing=32
			probability = 0.4,
		},
		{
			name = "shipwreck",
			where = { type = "constant", value = 1.0 },
			surface_nodes = { "mcl_core:sand", "mcl_core:gravel" },
			per_chunk = true,
			chunk_grid_spacing = 5,    -- MC spacing=24
			probability = 0.6,
		},
		{
			name = "village",
			where = { type = "constant", value = 1.0 },
			-- Ground upstream's generator accepts; the dispatch gate in
			-- mapgen.lua reads the same file.
			surface_nodes = village_surfaces,
			per_chunk = true,
			chunk_grid_spacing = 3,    -- proven value: villages placed reliably at
			                           -- this spacing across both blueprint eras
			no_water_above = true,     -- never anchor on the seabed
			probability = 0.7,         -- 70% of eligible chunks
		},
		{
			-- Ice spikes: snowy tundra (upstream: IcePlainsSpikes, on snow
			-- and snow-covered grass). Per-column zone (not
			-- register_decoration) so the dispatch can keep them out of
			-- village sites - spikes punched through village buildings.
			-- The engine applies surface_nodes and biomes to per-column
			-- zones as well; until 2026-12-19 it did not, and spikes grew
			-- in every biome, under water and in caves.
			name = "ice_spike",
			where = { type = "constant", value = 1.0 },
			surface_nodes = { snow_ground },
			biomes = { "snowy_tundra" },
			no_water_above = true,
			probability = 0.006,
			min_spacing = 9,
		},
		{
			-- Mossy boulders: taiga (upstream: MegaTaiga).
			name = "boulder",
			where = { type = "constant", value = 1.0 },
			surface_nodes = { "mcl_core:podzol", "mcl_core:dirt", "mcl_core:coarse_dirt" },
			biomes = { "taiga" },
			no_water_above = true,
			probability = 0.001,
			min_spacing = 10,
		},
		{
			name = "ocean_monument",
			where = { type = "constant", value = 1.0 },
			surface_nodes = { "mcl_core:sand", "mcl_core:gravel", "mcl_core:stone" },
			per_chunk = true,
			chunk_grid_spacing = 7,    -- MC spacing=32
			probability = 0.4,
		},
		{
			name = "jungle_temple",
			where = { type = "constant", value = 1.0 },
			biomes = { "jungle" },
			surface_nodes = { "mcl_core:dirt_with_grass" },
			per_chunk = true,
			chunk_grid_spacing = 7,    -- MC spacing=32
			probability = 0.5,
		},
		{
			name = "swamp_hut",
			where = { type = "constant", value = 1.0 },
			biomes = { "swamp" },
			surface_nodes = { "mcl_core:dirt_with_grass" },
			per_chunk = true,
			chunk_grid_spacing = 7,    -- MC spacing=32
			probability = 0.5,
		},
		{
			name = "pillager_outpost",
			where = { type = "constant", value = 1.0 },
			surface_nodes = { "mcl_core:dirt_with_grass", "mcl_core:podzol" },
			per_chunk = true,
			chunk_grid_spacing = 7,    -- MC spacing=32
			probability = 0.3,
		},
		{
			name = "woodland_mansion",
			where = { type = "constant", value = 1.0 },
			surface_nodes = { "mcl_core:dirt_with_grass" },
			per_chunk = true,
			chunk_grid_spacing = 16,   -- MC spacing=80
			probability = 0.3,
		},
		{
			name = "ocean_ruins",
			where = { type = "constant", value = 1.0 },
			surface_nodes = { "mcl_core:sand", "mcl_core:gravel" },
			per_chunk = true,
			chunk_grid_spacing = 4,    -- MC spacing=20
			probability = 0.5,
		},
		{
			name = "buried_treasure",
			where = { type = "constant", value = 1.0 },
			surface_nodes = { "mcl_core:sand", "mcl_core:gravel" },
			per_chunk = true,
			probability = 0.005,       -- no grid lock, MC spacing=1, but still per-chunk
		},
	},
	density = {
		type = "subtract",
		-- Minecraft-style terrain using nested splines.
		--
		-- Terrain height is driven by TWO independent noise axes:
		--   1. Continentalness (very large scale): ocean vs land vs mountains.
		--      spread=1024 so continents are huge regions, not per-chunk noise.
		--   2. Erosion (large scale): flat vs hilly WITHIN a continent.
		--      spread=512 so erosion zones are broad.
		--
		-- The terrain offset is a nested spline:
		--   offset = spline(continentalness) {
		--     ocean:  flat negative (below sea level)
		--     coast:  near zero (beaches)
		--     land:   nested spline(erosion) → flat or hilly
		--     inland: higher, with stronger erosion influence (mountains)
		--   }
		--
		-- This is fundamentally different from the old approach (single noise
		-- with fixed amplitude everywhere). With nested splines, a high-erosion
		-- area near the coast is gently rolling, while the same erosion value
		-- far inland produces mountains. The terrain TYPE depends on the
		-- COMBINATION of both axes.
		--
		-- River valleys: a separate ridges noise carves narrow valleys where
		-- the ridges value is near zero. This subtracts from the terrain
		-- density, creating lower terrain along river lines.
		--
		-- Composition: final = terrain - cave_carve
		--   terrain = y_gradient - offset - river_carve
		--   cave_carve = depth-gated tube noise (unchanged from before)
		a = {
			type = "subtract",
			a = {
				type = "subtract",
				-- y_gradient: +1 at Y=-32 (deep solid), -1 at Y=96 (high air).
				-- Surface (density=0) at Y=32 when offset=0.
				a = { type = "y_gradient", y_min = -32, y_max = 96, low = 1.0, high = -1.0 },
				-- terrain_offset: nested spline mapping continents × erosion
				-- to a height offset. Higher offset = higher terrain surface.
				b = {
					type = "add",
					-- Main offset from the nested spline (large-scale height)
					a = {
						type = "spline",
						-- Continentalness: range roughly -1.0 to +1.0.
						-- spread=1024, 4 octaves → large-scale regions with
						-- enough octave layering to avoid regular banding.
						input = {
							type = "noise",
							params = {
								offset = 0, scale = 1, spread = {x=1024, y=1024, z=1024},
								seed = 1337, octaves = 4, persist = 0.5,
							},
						},
						points = {
							-- Deep ocean: well below sea level (offset < 0 lowers terrain)
							{ location = -0.8, value = -0.35, derivative = 0.0 },
							-- Shallow ocean / coast transition
							{ location = -0.3, value = -0.12, derivative = 0.2 },
							-- Near-inland (just above sea level): erosion starts to matter
							{ location = 0.0, value = {
								-- Sub-spline on erosion: low erosion = slight hills,
								-- high erosion = flat near sea level.
								-- 4 octaves to avoid banding.
								noise = {
									offset = 0, scale = 1, spread = {x=512, y=512, z=512},
									seed = 7331, octaves = 4, persist = 0.5,
								},
								points = {
									{ location = -0.7, value = 0.12, derivative = 0.0 }, -- low erosion: gentle hills
									{ location =  0.3, value = 0.02, derivative = 0.0 }, -- high erosion: flat
								},
							}, derivative = 0.3 },
							-- Mid-inland: erosion has strong effect (mountains vs plains)
							{ location = 0.4, value = {
								noise = {
									offset = 0, scale = 1, spread = {x=512, y=512, z=512},
									seed = 7331, octaves = 4, persist = 0.5,
								},
								points = {
									{ location = -0.7, value = 0.45, derivative = 0.0 }, -- mountains (low erosion)
									{ location =  0.3, value = 0.05, derivative = 0.0 }, -- plains (high erosion)
								},
							}, derivative = 0.3 },
							-- Far inland: high plateaus regardless of erosion
							{ location = 1.0, value = 0.60, derivative = 0.2 },
						},
					},
					-- Fine detail: small high-frequency noise to break up the
					-- regularity of the large-scale splines. Without this, the
					-- terrain surface follows the spline too smoothly and the
					-- underlying noise lattice structure shows through as subtle
					-- stripes. A small amount of 3-octave noise at medium scale
					-- adds organic irregularity without changing the overall
					-- terrain shape. Scale=0.04 → only ±2 blocks of variation.
					b = {
						type = "noise",
						params = {
							offset = 0, scale = 0.04, spread = {x=160, y=160, z=160},
							seed = 9999, octaves = 3, persist = 0.5,
						},
					},
				},
			},
			-- river_carve: narrow valleys carved by ridges noise.
			-- Where the ridges (folded weirdness) value is near zero, we
			-- subtract a small amount to lower the terrain, creating river
			-- channels. The abs() produces a V-shape: zero at the river
			-- centerline, increasing away from it.
			-- 3 octaves (not 1!) so the ridge pattern isn't a perfect grid.
			b = {
				type = "multiply",
				a = {
					type = "clamp",
					input = {
						type = "subtract",
						a = 0.10,
						b = {
							type = "abs",
							input = {
								type = "noise",
								params = {
									offset = 0, scale = 1, spread = {x=200, y=200, z=200},
									seed = 5555, octaves = 3, persist = 0.5,
								},
							},
						},
					},
					min = 0.0, max = 0.10,
				},
				b = 0.10,
			},
		},
		-- cave_carve: depth-gated cave signal (subtracted from terrain)
		b = {
			type = "multiply",
			-- cave_signal: positive (up to 0.5) where cave noise is near zero,
			-- i.e. inside tunnel tubes. Clamped to [0, 1].
			a = {
				type = "clamp",
				input = {
					type = "subtract",
					a = 0.5,  -- cave tube threshold (higher = wider tunnels)
					b = {
						type = "abs",
						input = {
							type = "noise",
							params = {
								offset = 0, scale = 1, spread = {x=40, y=20, z=40},
								seed = 4242, octaves = 3, persist = 0.5,
							},
						},
					},
				},
				min = 0.0, max = 1.0,
			},
			-- depth_gate: 0 at/above Y=8 (never break surface), ramps to 4
			-- below Y=-20. y_gradient requires y_max > y_min.
			b = {
				type = "clamp",
				input = {
					type = "y_gradient",
					y_min = -20, y_max = 8, low = 4.0, high = 0.0,
				},
				min = 0.0, max = 4.0,
			},
		},
	},
})

-- Nether: enclosed dark terrain.
-- water_level = none: the old value (31) flooded the nether's lower 31 blocks
-- with WATER (drowning deaths on spawn). The MC lava sea needs a per-dimension
-- lava_level setting in the engine — future polish (see B4 in
-- docs/PROJECT_DIRECTION.md).
minetest.register_dimension("nether", {
	mapgen = "density",
	settings = {
		water_level = -31001,
	},
	fill_node = "mcl_nether:netherrack",
	ambient_light = 4,
	has_skylight = false,
	weather = "none",
	sky = {
		type = "regular",
		clouds = false,
		sky_color = {
			day_sky = "#300800", day_horizon = "#240606",
			dawn_sky = "#240606", dawn_horizon = "#180404",
			night_sky = "#180404", night_horizon = "#100202",
			indoors = "#0a0101",
		},
		fog = { fog_distance = 24 },
	},
	sun = { visible = false, sunrise_visible = false },
	moon = { visible = false },
	stars = { visible = false },
	biomegen = "density_select",
	biome_axes = {
		temperature = {
			type = "noise",
			params = { offset=0, scale=1, spread={x=60,y=60,z=60},
				seed=5566, octaves=2, persist=0.5 },
		},
		humidity = {
			type = "noise",
			params = { offset=0, scale=1, spread={x=80,y=80,z=80},
				seed=3344, octaves=2, persist=0.5 },
		},
	},
	-- A cavern between the bedrock floor (0) and roof (127): solid near
	-- both, open in the middle. The larger of a falling (floor) and a
	-- rising (ceiling) gradient, minus noise: uneven floors, hanging
	-- ceilings, and where the noise is low, pillars across the middle.
	density = {
		type = "subtract",
		a = {
			type = "max",
			a = { type = "y_gradient", y_min = 8, y_max = 56, low = 1.0, high = -0.6 },
			b = { type = "y_gradient", y_min = 84, y_max = 124, low = -0.6, high = 1.0 },
		},
		b = {
			type = "noise",
			params = { offset=0, scale=0.7, spread={x=30,y=30,z=30},
				seed=8282, octaves=3, persist=0.5 },
		},
	},
	-- Nether fortresses: rare structures with blaze spawners + nether brick
	-- corridors. MC fortress spacing=27, bastion spacing=27.
	feature_zones = {
		{
			name = "nether_fortress",
			where = { type = "constant", value = 1.0 },
			surface_nodes = { "mcl_nether:netherrack", "mcl_nether:soul_sand", "mcl_blackstone:soul_soil", "mcl_crimson:crimson_nylium" },
			per_chunk = true,
			chunk_grid_spacing = 6,  -- MC spacing=27 chunks / ~5 = 6
			probability = 0.5,       -- 50% of grid-eligible chunks
		},
		{
			name = "bastion_remnant",
			where = { type = "constant", value = 1.0 },
			surface_nodes = { "mcl_nether:netherrack", "mcl_nether:soul_sand", "mcl_blackstone:soul_soil", "mcl_crimson:crimson_nylium" },
			per_chunk = true,
			chunk_grid_spacing = 6,  -- MC spacing=27
			probability = 0.4,
		},
		{
			name = "nether_fossil",
			where = { type = "constant", value = 1.0 },
			surface_nodes = { "mcl_nether:soul_sand", "mcl_blackstone:soul_soil" },
			per_chunk = true,
			probability = 0.03,      -- ~3% of soul-sand chunks
		},
	},
})

-- End: floating islands in void
minetest.register_dimension("end", {
	mapgen = "density",
	settings = {
		water_level = -31001,  -- below -MAX_MAP_GENERATION_LIMIT = no water
	},
	fill_node = "mcl_end:end_stone",
	ambient_light = 0,
	has_skylight = false,
	weather = "none",
	own_time = true,
	time_of_day = 0,      -- eternal midnight (full starfield)
	time_speed = 0,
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
	biomegen = "density_select",
	biome_axes = {
		temperature = {
			type = "noise",
			params = { offset=0, scale=0.5, spread={x=100,y=100,z=100},
				seed=1234, octaves=1, persist=0.5 },
		},
		humidity = {
			type = "noise",
			params = { offset=0, scale=0.5, spread={x=120,y=120,z=120},
				seed=5678, octaves=1, persist=0.5 },
		},
	},
	density = {
		-- MC End layout: a GUARANTEED main island at (0,0), a void gap, then
		-- noise-driven outer islands far out. Composed as
		--   min( max(main_disc, outer_islands), y_band )
		-- where main_disc = radial falloff solid within r<48, air by r=96;
		-- outer_islands = island_noise minus a radial barrier that is 1
		-- inside r<900 and fades to 0 by r=1400 (so the void gap is real).
		-- The y_band (next min operand) constrains all islands to y 24..48.
		type = "min",
		a = {
			type = "max",
			a = {
				type = "radial", inner = 48, outer = 96, low = 1.0, high = -1.0,
			},
			b = {
				type = "subtract",
				a = {
					type = "noise",
					params = { offset=-0.2, scale=1, spread={x=50,y=30,z=50},
						seed=8274, octaves=3, persist=0.5 },
				},
				-- Barrier 2→0 over the gap: 2.0 exceeds any noise peak so the
				-- void gap is truly empty; islands fade in past r=900.
				b = {
					type = "radial", inner = 900, outer = 1400,
					low = 2.0, high = 0.0,
				},
			},
		},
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
		-- End cities: rare structures on end stone islands with purpur
		-- architecture, end rods, and loot. MC spacing=20 chunks.
		feature_zones = {
			{
				name = "end_city",
				where = { type = "constant", value = 1.0 },
				surface_nodes = { "mcl_end:end_stone" },
				per_chunk = true,
				chunk_grid_spacing = 4,  -- MC spacing=20 chunks / ~5 = 4
				probability = 0.6,       -- 60% of grid-eligible end-stone chunks
			},
			-- The End spikes, the exit portal podium, the crystals and
			-- the dragon are not a zone: end_fight.lua builds them on the
			-- server the first time a player enters the End.
			{
				name = "end_gateway",
				where = { type = "constant", value = 1.0 },
				surface_nodes = { "mcl_end:end_stone" },
				per_chunk = true,
				chunk_grid_spacing = 10, -- rare
				probability = 0.4,
			},
		},
	})

----------------------------------------------------------------------
-- Ore definitions (data, not code)
-- Standard register_ore — the density mapgen calls placeAllOres like
-- every other mapgen. Ores replace stone underground at various depths.
-- clust_scarcity = average nodes between clusters (higher = rarer).
-- clust_size = cluster bounding box (in nodes per axis).
-- clust_num_ores = max ore nodes per cluster.
----------------------------------------------------------------------

-- Helper: register a scatter ore vein with sensible defaults.
local function reg_ore(ore_node, def)
	def.ore_type = "scatter"
	def.ore = ore_node
	def.wherein = def.wherein or "mcl_core:stone"
	minetest.register_ore(def)
end

-- Overworld ores: upstream's own table (blobs, per-depth scatter ores in
-- stone and deepslate, springs), see ores.lua.
dofile(minetest.get_modpath("density_mapgen") .. "/ores.lua")

-- Bedrock floors (and the Nether's roof) are placed by the mapgen script,
-- which has no mcl_vars of its own: per dimension id, bands of
-- {outer = solid layer y, inner = last rough layer y, rough = bool}.
-- Dimension ids follow registration order (the engine's
-- DimensionManager::createDimensionFromDef: overworld 0, then the next free
-- id), so the nether registered above is 1. core.get_dimension_id cannot be
-- called during load.
local DIM_OVERWORLD, DIM_NETHER = 0, 1
core.ipc_set("density_mapgen:bedrock", {
	[DIM_OVERWORLD] = {
		{outer = mcl_vars.mg_bedrock_overworld_min, inner = mcl_vars.mg_bedrock_overworld_max,
			rough = mcl_vars.mg_bedrock_is_rough},
	},
	[DIM_NETHER] = {
		{outer = mcl_vars.mg_bedrock_nether_bottom_min, inner = mcl_vars.mg_bedrock_nether_bottom_max,
			rough = mcl_vars.mg_bedrock_is_rough},
		{outer = mcl_vars.mg_bedrock_nether_top_max, inner = mcl_vars.mg_bedrock_nether_top_min,
			rough = mcl_vars.mg_bedrock_is_rough},
	},
})

-- Nether quartz: netherrack veins (nether dimension)
reg_ore("mcl_nether:quartz_ore",
	{ wherein = "mcl_nether:netherrack", y_max = 128, y_min = 0,
	  clust_scarcity = 2000, clust_num_ores = 5, clust_size = 3 })

-- Nether glowstone: scattered blobs in netherrack (light source)
reg_ore("mcl_nether:glowstone",
	{ wherein = "mcl_nether:netherrack", y_max = 128, y_min = 0,
	  clust_scarcity = 1800, clust_num_ores = 8, clust_size = 4 })

-- Nether magma blocks: deep patches
reg_ore("mcl_nether:magma",
	{ wherein = "mcl_nether:netherrack", y_max = 32, y_min = 0,
	  clust_scarcity = 2500, clust_num_ores = 6, clust_size = 3 })

-- Nether lava pockets: dangerous but atmospheric
reg_ore("mcl_nether:nether_lava_source",
	{ wherein = "mcl_nether:netherrack", y_max = 48, y_min = 0,
	  clust_scarcity = 3000, clust_num_ores = 10, clust_size = 4 })

-- Ancient debris: extremely rare, deep in nether
reg_ore("mcl_nether:ancient_debris",
	{ wherein = "mcl_nether:netherrack", y_max = 32, y_min = 0,
	  clust_scarcity = 15000, clust_num_ores = 2, clust_size = 1 })

----------------------------------------------------------------------
-- Surface decorations (flowers, grass, etc.)
-- Standard register_decoration — the density mapgen calls placeAllDecos
-- like every other mapgen. DecoSimple places single-node or stacked
-- plants on the surface, filtered by biome and ground node.
----------------------------------------------------------------------

-- Tall grass: common on grassy biomes
minetest.register_decoration({
	deco_type = "simple", decoration = "mcl_flowers:tallgrass",
	place_on = {"mcl_core:dirt_with_grass"},
	biomes = {"plains", "forest"},
	fill_ratio = 0.5, height = 1,
})
-- Fern: taiga and snowy
minetest.register_decoration({
	deco_type = "simple", decoration = "mcl_flowers:fern",
	place_on = {"mcl_core:podzol", "mcl_core:dirt_with_grass", snow_ground},
	biomes = {"taiga", "snowy_tundra"},
	fill_ratio = 0.3, height = 1,
})
-- Dry grass: savanna
minetest.register_decoration({
	deco_type = "simple", decoration = "mcl_flowers:short_dry_grass",
	place_on = {"mcl_core:coarse_dirt"},
	biomes = {"savanna"},
	fill_ratio = 0.4, height = 1,
})
-- Dead bush: desert and savanna
minetest.register_decoration({
	deco_type = "simple", decoration = "mcl_core:deadbush",
	place_on = {"mcl_core:sand", "mcl_core:coarse_dirt"},
	biomes = {"desert", "savanna"},
	fill_ratio = 0.06, height = 1,
})

-- Flowers: scattered on grassy biomes (pick from a pool)
local common_flowers = {
	"mcl_flowers:poppy", "mcl_flowers:dandelion",
	"mcl_flowers:oxeye_daisy", "mcl_flowers:cornflower",
	"mcl_flowers:azure_bluet",
}
minetest.register_decoration({
	deco_type = "simple", decoration = common_flowers,
	place_on = {"mcl_core:dirt_with_grass"},
	biomes = {"plains", "forest"},
	fill_ratio = 0.04, height = 1,
})
-- Tulips: plains only
minetest.register_decoration({
	deco_type = "simple",
	decoration = {"mcl_flowers:tulip_red", "mcl_flowers:tulip_orange",
		"mcl_flowers:tulip_pink", "mcl_flowers:tulip_white"},
	place_on = {"mcl_core:dirt_with_grass"},
	biomes = {"plains"},
	fill_ratio = 0.02, height = 1,
})
-- Large bushes: forest only
minetest.register_decoration({
	deco_type = "simple",
	decoration = {"mcl_flowers:rose_bush", "mcl_flowers:peony",
		"mcl_flowers:lilac", "mcl_flowers:sunflower"},
	place_on = {"mcl_core:dirt_with_grass"},
	biomes = {"forest"},
	fill_ratio = 0.01, height = 2,
})

-- Cactus: desert
minetest.register_decoration({
	deco_type = "simple", decoration = "mcl_core:cactus",
	place_on = {"mcl_core:sand"},
	biomes = {"desert"},
	fill_ratio = 0.02, height = 3, height_max = 4,
})
-- Sugar cane: only adjacent to water (shorelines, riverbanks, swamps)
minetest.register_decoration({
	deco_type = "simple", decoration = "mcl_core:reeds",
	place_on = {"mcl_core:dirt_with_grass", "mcl_core:sand", "mcl_core:podzol"},
	biomes = {"plains", "forest", "beach", "swamp", "jungle", "taiga"},
	fill_ratio = 0.05, height = 2, height_max = 3,
	-- Require at least 1 adjacent water block. Without this, sugar cane
	-- spawns anywhere in the biome (including the middle of a desert).
	spawn_by = {"mcl_core:water_source"},
	num_spawn_by = 1,
})

-- Mushrooms: dark forest floor
minetest.register_decoration({
	deco_type = "simple",
	decoration = {"mcl_mushrooms:mushroom_brown", "mcl_mushrooms:mushroom_red"},
	place_on = {"mcl_core:dirt_with_grass"},
	biomes = {"forest"},
	fill_ratio = 0.02, height = 1,
})

-- Lily pads: on water near beaches
minetest.register_decoration({
	deco_type = "simple", decoration = "mcl_flowers:waterlily",
	place_on = {"mcl_core:water_source"},
	biomes = {"beach", "plains"},
	fill_ratio = 0.05, height = 1,
})

-- Chorus plants: sparse on end stone islands (End dimension)
minetest.register_decoration({
	deco_type = "simple", decoration = "mcl_end:chorus_plant",
	place_on = {"mcl_end:end_stone"},
	biomes = {"end_barrens"},
	fill_ratio = 0.01, height = 3, height_max = 4,
})

-- Nether decorations (MC parity): crimson vegetation in the crimson
-- forest, sprouts on soul sand, sparse eternal fire on netherrack.
minetest.register_decoration({
	deco_type = "simple", decoration = "mcl_crimson:crimson_roots",
	place_on = {"mcl_crimson:crimson_nylium"},
	biomes = {"crimson_forest"},
	fill_ratio = 0.12, height = 1,
})
minetest.register_decoration({
	deco_type = "simple", decoration = "mcl_crimson:crimson_fungus",
	place_on = {"mcl_crimson:crimson_nylium"},
	biomes = {"crimson_forest"},
	fill_ratio = 0.02, height = 1,
})
minetest.register_decoration({
	deco_type = "simple", decoration = "mcl_crimson:nether_sprouts",
	place_on = {"mcl_nether:soul_sand", "mcl_blackstone:soul_soil"},
	biomes = {"soul_sand_valley"},
	fill_ratio = 0.08, height = 1,
})
minetest.register_decoration({
	deco_type = "simple", decoration = "mcl_fire:eternal_fire",
	place_on = {"mcl_nether:netherrack"},
	biomes = {"nether_wastes"},
	fill_ratio = 0.006, height = 1,
})

----------------------------------------------------------------------
-- Tree variety via schematic decorations (single-chunk, safe).
-- These use the .mts files shipped with mcl_core/mcl_mangrove/etc.
----------------------------------------------------------------------
local mcl_core_modpath = core.get_modpath("mcl_core")

-- Jungle trees: savanna biome (we don't have a jungle biome yet, but
-- acacia and jungle trees add visual variety to savanna/desert edges)
minetest.register_decoration({
	deco_type = "schematic",
	schematic = mcl_core_modpath .. "/schematics/mcl_core_jungle_tree.mts",
	place_on = {"mcl_core:coarse_dirt"},
	biomes = {"savanna"},
	fill_ratio = 0.005,
	flags = "place_center_x, place_center_z",
	rotation = "random",
})

-- Acacia trees: savanna
minetest.register_decoration({
	deco_type = "schematic",
	schematic = mcl_core_modpath .. "/schematics/mcl_core_acacia_1.mts",
	place_on = {"mcl_core:coarse_dirt"},
	biomes = {"savanna"},
	fill_ratio = 0.01,
	flags = "place_center_x, place_center_z",
	rotation = "random",
})

-- Huge mushrooms: forest (rare, adds Minecraft-like variety)
local mcl_mushrooms_modpath = core.get_modpath("mcl_mushrooms")
if mcl_mushrooms_modpath then
	-- NOTE: no random rotation - the schematic bakes directional cap-variant
	-- nodes (faces encoded in the node name); rotating positions without
	-- rotating the face bits puts the porous interior texture on the outside.
	minetest.register_decoration({
		deco_type = "schematic",
		schematic = mcl_mushrooms_modpath .. "/schematics/mcl_mushrooms_huge_red.mts",
		place_on = {"mcl_core:dirt_with_grass"},
		biomes = {"forest"},
		fill_ratio = 0.002,
		flags = "place_center_x, place_center_z",
	})
end

----------------------------------------------------------------------
-- Tier-1 surface decorations from Mineclonia's own mcl_structures
-- schematics (WTFPL/CC community content, no Mojang assets):
--   * coral reefs x5 species x2 shapes (warm ocean floor)
--   * ice spikes (snowy tundra, patchy via the upstream noise)
--   * mossy boulders (taiga, small 3x as likely as large)
-- Placement rules mirror upstream mcl_biomes/mcl_structures
-- registrations, adapted to our biome set. Coral fans/pieces use
-- meshoptions param2 (not orientation), so rotation="random" is safe;
-- all template air cells are prob-0 never-place, so nothing carves
-- water or terrain.
----------------------------------------------------------------------
local dm_modpath = core.get_modpath("density_mapgen")

-- Coral reefs: ocean floor (sand/gravel), y <= -10, patchy noise
local coral_noise = {
	offset = -0.0085,
	scale = 0.002,
	spread = {x = 25, y = 120, z = 25},
	seed = 235,
	octaves = 5,
	persist = 1.8,
	lacunarity = 3.5,
	flags = "absvalue",
}
local coral_species = {"brain", "horn", "bubble", "tube", "fire"}
for _, sp in ipairs(coral_species) do
	for variant = 1, 2 do
		minetest.register_decoration({
			deco_type = "schematic",
			schematic = dm_modpath .. "/schematics/mcl_structures_coral_"
				.. sp .. "_" .. variant .. ".mts",
			place_on = {"mcl_core:sand", "mcl_core:gravel", "mcl_core:dirt"},
			fill_ratio = 0.002,
			biomes = {"ocean"},
			y_min = -62,
			y_max = -10,
			rotation = "random",
			flags = "place_center_x, place_center_z, force_placement",
		})
	end
end

-- Register the mapgen-env script for feature placement callback
-- (trees, structures, etc. via register_on_feature_placement)
local modpath = core.get_modpath(core.get_current_modname())
core.register_mapgen_script(modpath .. "/mapgen.lua")

----------------------------------------------------------------------
-- Dungeon loot: fill chests placed by the mapgen callback.
-- The mapgen env can't access inventory/metadata, so the mapgen script
-- only places the chest NODE. This ABM runs in the server env when the
-- chest is first loaded, fills it with random loot, then removes itself
-- (by setting a metadata flag so it only fires once per chest).
----------------------------------------------------------------------
local loot_items = {
	{ item = "mcl_core:apple_gold", weight = 5, min = 1, max = 2 },
	{ item = "mcl_core:iron_ingot", weight = 20, min = 1, max = 4 },
	{ item = "mcl_core:gold_ingot", weight = 15, min = 1, max = 3 },
	{ item = "mcl_core:diamond",    weight = 5, min = 1, max = 2 },
	{ item = "mcl_core:coal_lump",  weight = 30, min = 3, max = 8 },
	{ item = "mcl_mobitems:bone",       weight = 20, min = 2, max = 6 },
	{ item = "mcl_core:stick",      weight = 15, min = 1, max = 4 },
	{ item = "mcl_mobitems:string",     weight = 15, min = 1, max = 3 },
	{ item = "mcl_mobitems:gunpowder",  weight = 10, min = 1, max = 3 },
	{ item = "mcl_tools:pick_iron", weight = 8, min = 1, max = 1 },
	{ item = "mcl_tools:sword_stone", weight = 8, min = 1, max = 1 },
	{ item = "mcl_farming:bread",   weight = 15, min = 1, max = 2 },
	{ item = "mcl_dyes:red",   weight = 12, min = 2, max = 5 },
	{ item = "mcl_core:emerald",    weight = 3, min = 1, max = 1 },
}

minetest.register_abm({
	label = "Fill dungeon chests",
	nodenames = {"mcl_chests:chest"},
	neighbors = {"mcl_core:cobble", "mcl_core:sandstone"},
	interval = 1,
	chance = 1,
	catch_up = false,
	action = function(pos, node)
		local meta = minetest.get_meta(pos)
		if meta:get_string("dungeon_filled") == "true" then return end
		meta:set_string("dungeon_filled", "true")

		local seed = pos.x * 37 + pos.z * 53 + pos.y * 17
		local pr = PseudoRandom(seed)
		local inv = meta:get_inventory()
		inv:set_size("main", 27)
		local num_items = pr:next(2, 5)
		local used_slots = {}
		for _ = 1, num_items do
			local total_weight = 0
			for _, e in ipairs(loot_items) do total_weight = total_weight + e.weight end
			local roll = pr:next(1, total_weight)
			local chosen = loot_items[1]
			for _, e in ipairs(loot_items) do
				roll = roll - e.weight
				if roll <= 0 then chosen = e break end
			end
			local slot = pr:next(1, 27)
			for _ = 1, 10 do
				if not used_slots[slot] then break end
				slot = pr:next(1, 27)
			end
			used_slots[slot] = true
			local count = pr:next(chosen.min, chosen.max)
			inv:set_stack("main", slot, ItemStack(chosen.item .. " " .. count))
		end
		meta:set_string("infotext", "Dungeon Chest")
	end,
})

-- Activate blaze spawners placed by the nether fortress generator.
-- The mapgen env can't call setup_spawner, so we do it here when the
-- spawner block is first loaded near nether brick (fortress context).
if mcl_mobspawners and mcl_mobspawners.setup_spawner then
	minetest.register_abm({
		label = "Activate fortress blaze spawners",
		nodenames = {"mcl_mobspawners:spawner"},
		neighbors = {"mcl_nether:nether_brick"},
		interval = 2,
		chance = 1,
		catch_up = false,
		action = function(pos, node)
			local meta = minetest.get_meta(pos)
			if meta:get_string("fortress_spawner") == "true" then return end
			meta:set_string("fortress_spawner", "true")
			mcl_mobspawners.setup_spawner(pos, "mobs_mc:blaze")
			meta:set_string("infotext", "Blaze Spawner")
		end,
	})
end

-- Strongholds (placed by the mapgen from upstream's ring layout and portal
-- room schematic): the chests get upstream's loot and the spawner its
-- silverfish once the room is loaded. Gated on the structure registry, so
-- no other chest or spawner is touched.
local stronghold_loot = {{
	stacks_min = 2,
	stacks_max = 3,
	items = {
		{ itemstring = "mcl_core:apple", weight = 15, amount_min = 1, amount_max = 3 },
		{ itemstring = "mcl_farming:bread", weight = 15, amount_min = 1, amount_max = 3 },
		{ itemstring = "mcl_core:iron_ingot", weight = 10, amount_min = 1, amount_max = 5 },
		{ itemstring = "mcl_throwing:ender_pearl", weight = 10, amount_min = 1, amount_max = 1 },
		{ itemstring = "mcl_redstone:redstone", weight = 5, amount_min = 4, amount_max = 9 },
		{ itemstring = "mcl_core:gold_ingot", weight = 5, amount_min = 1, amount_max = 3 },
		{ itemstring = "mcl_tools:pick_iron", weight = 5 },
		{ itemstring = "mcl_tools:sword_iron", weight = 5 },
		{ itemstring = "mcl_armor:helmet_iron", weight = 5 },
		{ itemstring = "mcl_armor:chestplate_iron", weight = 5 },
		{ itemstring = "mcl_armor:leggings_iron", weight = 5 },
		{ itemstring = "mcl_armor:boots_iron", weight = 5 },
		{ itemstring = "mcl_core:diamond", weight = 3, amount_min = 1, amount_max = 3 },
		{ itemstring = "mcl_jukebox:record_mellohi", weight = 1 },
		{ itemstring = "mcl_mobitems:leather", weight = 1, amount_min = 1, amount_max = 5 },
		{ itemstring = "mcl_mobitems:saddle", weight = 1 },
		{ itemstring = "mcl_mobitems:iron_horse_armor", weight = 1 },
		{ itemstring = "mcl_mobitems:gold_horse_armor", weight = 1 },
		{ itemstring = "mcl_mobitems:diamond_horse_armor", weight = 1 },
		{ itemstring = "mcl_core:apple_gold", weight = 1 },
	},
}}

local function in_stronghold(pos)
	for _, s in pairs(mcl_levelgen.get_structures_at(pos, true)) do
		if s.data == "mcl_levelgen:stronghold" then
			return true
		end
	end
	return false
end

minetest.register_abm({
	label = "Fill stronghold chests, set up their silverfish spawner",
	nodenames = {"mcl_chests:chest_small", "mcl_mobspawners:spawner"},
	neighbors = {"mcl_core:stonebrick"},
	interval = 2,
	chance = 1,
	catch_up = false,
	action = function(pos, node)
		local meta = minetest.get_meta(pos)
		if meta:get_string("stronghold_done") == "true" or not in_stronghold(pos) then
			return
		end
		meta:set_string("stronghold_done", "true")
		if node.name == "mcl_mobspawners:spawner" then
			if mcl_mobspawners and mcl_mobspawners.setup_spawner then
				mcl_mobspawners.setup_spawner(pos, "mobs_mc:silverfish")
			end
			return
		end
		local pr = PseudoRandom(pos.x * 37 + pos.z * 53 + pos.y * 17)
		local inv = meta:get_inventory()
		inv:set_size("main", 27)
		if mcl_loot and mcl_loot.get_multi_loot then
			mcl_loot.fill_inventory(inv, "main",
				mcl_loot.get_multi_loot(stronghold_loot, pr), pr)
		end
	end,
})

dofile(modpath .. "/end_fight.lua")

-- /locate <structure>: the nearest structure of that kind in the player's
-- dimension. Built ones come from the structure registry; where none is
-- built nearer, the nearest chunk not generated yet that the mapgen will
-- try one in is predicted with core.locate_feature (the zone grid and
-- roll, without the terrain gates, so it is labelled a prediction). Strongholds come from their
-- fixed ring layout.
local shared = mcl_levelgen.structures_shared
minetest.register_chatcommand("locate", {
	params = "<structure>",
	description = "Find the nearest structure of a kind (e.g. nether_fortress, stronghold, village)",
	privs = {debug = true},
	func = function(name, param)
		local player = minetest.get_player_by_name(name)
		if not player then
			return false, "Not in game."
		end
		local kind = param:trim()
		local id = shared.ids[kind]
		if not id then
			local kinds = {}
			for k in pairs(shared.ids) do kinds[#kinds + 1] = k end
			table.sort(kinds)
			return false, "Unknown structure. Known: " .. table.concat(kinds, ", ")
		end
		local pos = vector.round(player:get_pos())
		local dim = player:get_dimension()
		local function dist(p)
			return math.floor(math.sqrt((p.x - pos.x) ^ 2 + (p.z - pos.z) ^ 2))
		end
		if kind == "stronghold" then
			if dim ~= "overworld" then
				return false, "Strongholds are in the overworld."
			end
			local best
			for _, p in ipairs(mcl_biome_dispatch.get_stronghold_positions()) do
				if not best or dist(p) < dist(best) then best = p end
			end
			return true, ("Stronghold at %s, %d blocks away"):format(
				minetest.pos_to_string(best), dist(best))
		end
		local best
		for _, b in ipairs(mcl_levelgen.get_structures_by_id(id, dim)) do
			local c = vector.new(math.floor((b.min.x + b.max.x) / 2),
				math.floor((b.min.y + b.max.y) / 2),
				math.floor((b.min.z + b.max.z) / 2))
			if not best or dist(c) < dist(best) then best = c end
		end
		-- Chunks already generated have had their chance: only one still
		-- to be generated is a prediction.
		local p1
		for _, c in ipairs(minetest.locate_feature(kind, pos, 4000, dim, 64) or {}) do
			if not c.generated then p1 = c break end
		end
		if p1 and (not best or dist(p1) + 200 < dist(best)) then
			return true, ("No %s found yet; the nearest place one may be "
				.. "generated is around (%d, ~, %d), %d blocks away"):format(
				kind, p1.x, p1.z, dist(p1))
		end
		if best then
			return true, ("%s at %s, %d blocks away"):format(kind,
				minetest.pos_to_string(best), dist(best))
		end
		return false, ("No %s found within 4000 blocks in the %s"):format(kind, dim)
	end,
})


-- Counted, not typed: the figure here was "12 biomes" for as long as the
-- port has registered 18.
local biome_count = 0
for _ in pairs(minetest.registered_biomes) do biome_count = biome_count + 1 end
minetest.log("action", "[density_mapgen] registered 3 density dimensions + " ..
	biome_count .. " biomes + ores + decorations + dungeon loot")

-- Zone hits are logged by the mapgen callback as [MGDENSITY-ZONE] lines
-- (the emerge-thread Lua state is separate from this env, so an in-memory
-- tally here would always read empty).
