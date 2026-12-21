------------------------------------------------------------------------
-- Village request queue, shared between Lua states.
--
-- Safe to dofile() from any state (the server thread or an emerge
-- thread's mapgen environment): it touches nothing but core.ipc_*.
-- init.lua assigns the result to mcl_villages.enqueue_request; the
-- density engine's feature-zone dispatch dofiles this file directly.
--
-- Each request gets its own slot, numbered 1..n under IPC_PREFIX. The
-- number is reserved with an atomic compare-and-swap, so concurrent
-- emerge threads can't lose one or overwrite each other's request; the
-- request is written into its slot afterwards.
--
-- The server thread takes the slots in order and stops at the first one
-- that holds no request yet (see init.lua). The order matters: when the
-- counter was what the server waited for, a server step could read the
-- new count before the request was written, consume the empty slot, and
-- the village was never built (seen once in twenty sites).
------------------------------------------------------------------------

local IPC_PREFIX = "mcl_villages:request:"

return function(req)
	local n
	repeat
		local cur = core.ipc_get(IPC_PREFIX .. "count")
		n = (cur or 0) + 1
	until core.ipc_cas(IPC_PREFIX .. "count", cur, n)
	core.ipc_set(IPC_PREFIX .. n, req)
end
