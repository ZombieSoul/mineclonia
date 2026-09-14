-- mcp_agent/init.lua
-- HTTP long-poll bridge between this running Luanti server and an external
-- MCP server process. The mod is the HTTP *client* (Luanti has no inbound
-- listener); the MCP server runs an HTTP listener on localhost and HOLDS the
-- /poll response open until there's work (long-poll), so polling is cheap.
--
-- CRITICAL: core.request_http_api() MUST be called at top-level mod scope so
-- checkWhitelisted (s_security.cpp) sees the current mod name. Calling it from
-- inside a callback returns nil. This is the #1 way the bridge silently fails.

local modpath = core.get_modpath(core.get_current_modname())
local http = core.request_http_api()
if not http then
	core.log("error", "[mcp_agent] no HTTP api. Add 'secure.http_mods = mcp_agent' to the server config.")
	-- Don't error out — let the rest of the server run. Tools just won't be reachable.
	return
end

local MCP_URL   = core.settings:get("mcp_agent.url") or "http://127.0.0.1:8765"
local BRIDGE_SECRET = core.settings:get("mcp_agent.secret") or ""
local SERVER_ID = core.settings:get("mcp_agent.server_id") or "default"
local POLL_TIMEOUT = 30   -- seconds; the MCP server holds open up to ~28s

local dispatch = dofile(modpath .. "/tools.lua")
local capture  = dofile(modpath .. "/capture.lua")

-- Wire the capture store into tools so dimension_manifest can report stats.
capture.init(function() end)
dispatch._set_capture_store(capture.store)

-- Results the mod is waiting to post back to the MCP server (collected into the
-- next /poll request body as a batch).
local pending_results = {}

local function post_result(id, ok, payload)
	pending_results[#pending_results + 1] = { id = id, ok = ok, result = payload }
end

local function handle_batch(batch)
	-- batch = { requests = { {id, method, params}, ... } }
	local reqs = batch.requests
	if type(reqs) ~= "table" then return end
	for _, req in ipairs(reqs) do
		local fn = dispatch[req.method]
		if not fn then
			post_result(req.id, false, { error = "unknown method: " .. tostring(req.method) })
		else
			local ok, res = pcall(fn, req.params or {})
			if ok then
				post_result(req.id, true, res)
			else
				post_result(req.id, false, { error = tostring(res) })
			end
		end
	end
end

-- Bridge auth: send the shared secret (if configured) so the MCP server can
-- reject posts from anything that hasn't read the same config value.
local function poll_headers()
	local headers = { "Content-Type: application/json" }
	if BRIDGE_SECRET ~= "" then
		headers[#headers + 1] = "X-MCP-Secret: " .. BRIDGE_SECRET
	end
	return headers
end

local function poll()
	-- SNAPSHOT pending_results into a local and clear the global before the fetch:
	-- results posted during the in-flight fetch go into the NEXT batch.
	local snapshot = pending_results
	pending_results = {}
	http.fetch({
		url = MCP_URL .. "/poll",
		method = "POST",
		data = core.write_json({ server_id = SERVER_ID, results = snapshot }),
		timeout = POLL_TIMEOUT,
		extra_headers = poll_headers(),
	}, function(res)
		if res.completed and res.succeeded and res.code == 200 and res.data and res.data ~= "" then
			local ok, batch = pcall(core.parse_json, res.data)
			if ok and batch then
				handle_batch(batch)
			elseif not ok then
				core.log("warning", "[mcp_agent] bad JSON from MCP server: " .. tostring(batch))
			end
		end
		-- Re-arm. Small delay so a connection error doesn't spin a tight loop.
		core.after(0.2, poll)
	end)
end

core.log("action", "[mcp_agent] bridge started, polling " .. MCP_URL)
poll()   -- start the long-poll loop at load time
