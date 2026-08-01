-- capture.lua
-- on_generated snapshot hook. Captures per-chunk data only available during
-- generation (biomemap, heightmap, gennotify, the in-progress vmanip) into a
-- per-dimension ring buffer that tools.lua reads later.
--
-- Returns a module: M.init(post_result) registers the hook; M.store is the data.

local M = {}
M.store = {}   -- { [dim_id] = { rec, ... } }

-- Memory budget: a full chunk's data table is ~80^3 = 512K content ids.
-- Keep full node arrays for only the most recent N chunks; older records keep
-- metadata only (tools.lua re-reads the world via get_voxel_manip when needed).
local MAX_CHUNKS_PER_DIM = 256
local FULL_KEEP = 4

-- Compact summary of a gennotify table so we don't hold position arrays forever.
local function summarize_gennotify(gn)
	if not gn then return nil end
	local out = { events = {}, custom_keys = {} }
	for k, v in pairs(gn) do
		if k ~= "custom" and type(v) == "table" then
			out.events[k] = #v
		end
	end
	if gn.custom then
		for k, _ in pairs(gn.custom) do
			out.custom_keys[#out.custom_keys + 1] = k
		end
	end
	return out
end

function M.init(post_result)
	-- Enable the gennotify channels we want to observe. set_gen_notify is callable
	-- anytime from the server thread. Decoration ids are not known until after
	-- mods load; this flags-only call covers caves/dungeons. Custom ids for
	-- mcl_levelgen channels are set by that mod itself.
	local ok, err = pcall(core.set_gen_notify, {
		cave_begin = true, cave_end = true,
		large_cave_begin = true, large_cave_end = true,
		dungeon = true, temple = true, decoration = true,
	})
	if not ok then
		core.log("warning", "[mcp_agent] set_gen_notify failed: " .. tostring(err))
	end

	-- register_on_generated in THIS fork: server-env signature is
	--   function(minp, maxp, blockseed, dim_id)
	-- (4 args, no vmanip). It runs on the emerge thread with DimContextGuard
	-- active, so get_mapgen_object works here (s_env.cpp:118, l_mapgen.cpp:2264 layer-2).
	core.register_on_generated(function(minp, maxp, blockseed, dim_id)
		dim_id = dim_id or 0

		-- Wrap the whole capture so a mapgen-object failure can never break generation.
		local ok, err = pcall(function()
			-- These may throw or return nil depending on mapgen type; guard each.
			local vm        = core.get_mapgen_object("voxelmanip")
			local data      = vm and vm:get_data() or nil
			local biomemap  = core.get_mapgen_object("biomemap")   -- may be nil
			local heightmap = core.get_mapgen_object("heightmap")  -- may be nil
			local gennotify = core.get_mapgen_object("gennotify")  -- may be nil

			local dim_store = M.store[dim_id] or {}
			local rec = {
				dim = dim_id,
				minp = { x = minp.x, y = minp.y, z = minp.z },
				maxp = { x = maxp.x, y = maxp.y, z = maxp.z },
				blockseed = blockseed,
				captured_at = core.get_us_time(),
				biomemap = biomemap,
				heightmap = heightmap,
				gennotify_summary = summarize_gennotify(gennotify),
				-- data attached below (large); kept only for recent chunks
			}

			-- Drop the full node array from records now out of the FULL_KEEP window
			-- to bound memory. We keep the most recent FULL_KEEP chunks' data.
			if #dim_store >= FULL_KEEP then
				local old = dim_store[#dim_store - FULL_KEEP + 1]
				if old then old.data = nil end
			end
			rec.data = data

			dim_store[#dim_store + 1] = rec
			if #dim_store > MAX_CHUNKS_PER_DIM then table.remove(dim_store, 1) end
			M.store[dim_id] = dim_store
		end)
		if not ok then
			core.log("warning", "[mcp_agent] on_generated capture failed: " .. tostring(err))
		end
	end)
end

return M
