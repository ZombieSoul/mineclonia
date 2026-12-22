------------------------------------------------------------------------
-- Structure data shared by the mapgen thread and the server.
--
-- Safe to dofile() from either Lua state: it touches nothing but
-- core.ipc_*, PseudoRandom and plain tables. The mapgen thread
-- (density_mapgen/mapgen.lua) reports each structure it places with
-- M.enqueue; the server (init.lua of this mod) takes the queue and keeps
-- the structure registry that mcl_levelgen.get_structures_at reads.
------------------------------------------------------------------------

local M = {}

-- Structure ids as the game's consumers know them (upstream's
-- mcl_levelgen ids: the spawners, the witch-hut cat, the achievements and
-- the dolphins look for these strings). Key: the density_mapgen zone or
-- placement name.
M.ids = {
	nether_fortress = "mcl_levelgen:nether_fortress",
	bastion_remnant = "mcl_levelgen:bastion_remnant",
	nether_fossil = "mcl_levelgen:nether_fossil",
	ruined_portal = "mcl_levelgen:ruined_portal",
	swamp_hut = "mcl_levelgen:swamp_hut",
	pillager_outpost = "mcl_levelgen:pillager_outpost",
	ocean_monument = "mcl_levelgen:ocean_monument",
	ocean_ruins = "mcl_levelgen:ocean_ruin_cold",
	shipwreck = "mcl_levelgen:shipwreck",
	buried_treasure = "mcl_levelgen:buried_treasure",
	desert_temple = "mcl_levelgen:desert_pyramid",
	jungle_temple = "mcl_levelgen:jungle_temple",
	igloo = "mcl_levelgen:igloo",
	desert_well = "mcl_levelgen:desert_well",
	woodland_mansion = "mcl_levelgen:woodland_mansion",
	trail_ruins = "mcl_levelgen:trail_ruins",
	trial_chambers = "mcl_levelgen:trial_chambers",
	ancient_city = "mcl_levelgen:ancient_city",
	mineshaft = "mcl_levelgen:mineshaft",
	stronghold = "mcl_levelgen:stronghold",
	village = "mcl_levelgen:village",
	end_city = "mcl_end:end_city",
	end_gateway = "mcl_levelgen:end_gateway",
}

-- Extent of each structure around its anchor: horizontal radius, depth
-- below and height above the anchor's y. Generous on purpose (upstream's
-- structure boxes are, too): they decide where structure spawns and
-- achievements apply, not what was built.
M.extents = {
	nether_fortress = {26, 4, 16},
	bastion_remnant = {24, 4, 24},
	nether_fossil = {6, 2, 8},
	ruined_portal = {6, 4, 10},
	swamp_hut = {5, 2, 8},
	pillager_outpost = {16, 2, 24},
	ocean_monument = {24, 4, 24},
	ocean_ruins = {8, 4, 8},
	shipwreck = {10, 4, 8},
	buried_treasure = {1, 2, 1},
	desert_temple = {12, 12, 16},
	jungle_temple = {8, 4, 12},
	igloo = {5, 12, 6},
	desert_well = {3, 2, 5},
	woodland_mansion = {24, 2, 20},
	trail_ruins = {10, 6, 4},
	trial_chambers = {20, 4, 16},
	ancient_city = {24, 8, 16},
	mineshaft = {10, 4, 6},
	stronghold = {16, 6, 12},
	village = {48, 8, 24},
	end_city = {16, 2, 40},
	end_gateway = {2, 3, 3},
}

local QUEUE = "mcl_levelgen_shim:structure:"

-- Report a placed structure: DIM_ID is the engine's numeric dimension id,
-- NAME a key of M.ids, (X, Y, Z) its anchor. MINP/MAXP override the
-- extent table (villages pass their real bounds). Each report gets its own
-- slot, reserved with a compare-and-swap so concurrent emerge threads can't
-- lose one; the server takes the slots in order (see init.lua).
function M.enqueue(dim_id, name, x, y, z, minp, maxp)
	local id = M.ids[name]
	if not id then
		return
	end
	if not minp then
		local e = M.extents[name] or {8, 4, 8}
		minp = {x = x - e[1], y = y - e[2], z = z - e[1]}
		maxp = {x = x + e[1], y = y + e[3], z = z + e[1]}
	end
	local n
	repeat
		local cur = core.ipc_get(QUEUE .. "count")
		n = (cur or 0) + 1
	until core.ipc_cas(QUEUE .. "count", cur, n)
	core.ipc_set(QUEUE .. n, {
		dim = dim_id, id = id, name = name,
		minp = minp, maxp = maxp, anchor = {x = x, y = y, z = z},
	})
end
M.QUEUE = QUEUE

------------------------------------------------------------------------
-- Strongholds: upstream's ring layout (mcl_strongholds of the 2026-06-13
-- base), 128 strongholds in 8 rings around the origin, from the map seed.
-- Each position is snapped to the centre of its mapgen chunk so the
-- portal room never crosses a chunk border; the y is the centre of the
-- mapgen chunk layer that holds y = -72, deep in the stone.
------------------------------------------------------------------------

local stronghold_rings = {
	{ amount = 3, min = 1408, max = 2688 },
	{ amount = 6, min = 4480, max = 5760 },
	{ amount = 10, min = 7552, max = 8832 },
	{ amount = 15, min = 10624, max = 11904 },
	{ amount = 21, min = 13696, max = 14976 },
	{ amount = 28, min = 16768, max = 18048 },
	{ amount = 36, min = 19840, max = 21120 },
	{ amount = 9, min = 22912, max = 24192 },
}

-- Mapgen chunk k spans nodes [80k - 32, 80k + 47] (chunksize 5, centred
-- at -chunksize/2 mapblocks); its centre is 80k + 8.
local CHUNK = 80
local function chunk_centre(v)
	local k = math.floor((v + 32) / CHUNK)
	return k * CHUNK + 8
end
M.chunk_centre = chunk_centre

local cache = {}
-- SEED: the "seed" map setting (a string). Returns a list of positions.
function M.stronghold_positions(seed)
	if cache[seed] then
		return cache[seed]
	end
	local s = tonumber(seed) or 0
	local pr = PseudoRandom(math.floor(math.fmod(s, 2147483647)))
	local list = {}
	for _, ring in ipairs(stronghold_rings) do
		local angle = pr:next(0, 32767) / 32767 * (math.pi * 2)
		for _ = 1, ring.amount do
			local dist = pr:next(ring.min, ring.max)
			table.insert(list, {
				x = chunk_centre(math.floor(math.cos(angle) * dist + 0.5)),
				y = chunk_centre(-72),
				z = chunk_centre(math.floor(math.sin(angle) * dist + 0.5)),
			})
			angle = math.fmod(angle + (math.pi * 2) / ring.amount, math.pi * 2)
		end
	end
	cache[seed] = list
	return list
end

return M
