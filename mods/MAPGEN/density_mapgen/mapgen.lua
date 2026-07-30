-- mapgen.lua: runs in the MAPGEN environment (separate Lua state).
-- Feature-placement callback: called once per chunk with the vmanip +
-- feature-hit positions. Currently a stub — will be populated with
-- tree/ore/structure placement in Phase 3.

core.register_on_feature_placement(function(vm, hits)
	-- Phase 3 will place trees, ores, flowers here based on the
	-- feature zone hits. For now this is a no-op — the density
	-- terrain + biome surface layering handles the basic world.
end)

core.log("action", "[density_mapgen] mapgen script loaded")
