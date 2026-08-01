-- palette.lua
-- Color maps for rendering nodes and biomes to PNG.
-- Returned module: node_color(name) and biome_color(name).
-- All colors are {r,g,b} in 0-255. node_color returns the color for a node NAME
-- string (not content id). biome_color is keyed by biome NAME so designed-vs-actual
-- PNGs use identical colors and diffs are visible.

local M = {}

-- Explicit node colors by (mod-prefixed) name. Names not here fall back by group/keyword.
local node_table = {
	-- common overworld/stones
	["air"]              = {240, 240, 240},
	["ignore"]           = {255, 0, 255},   -- MAGENTA: ungenerated terrain (the spawn bug)
	["mcl_core:stone"]   = {128, 128, 128},
	["mcl_core:dirt"]    = {134, 96, 67},
	["mcl_core:dirt_with_grass"] = {110, 170, 80},
	["mcl_core:grass"]   = {110, 170, 80},
	["mcl_core:sand"]    = {218, 203, 118},
	["mcl_core:sandstone"] = {224, 210, 132},
	["mcl_core:water_source"] = {60, 100, 200},
	["mcl_core:water_flowing"] = {60, 100, 200},
	["mcl_core:lava_source"] = {220, 100, 30},
	["mcl_core:lava_flowing"] = {220, 100, 30},
	["mcl_core:snowblock"] = {245, 245, 250},
	["mcl_core:ice"]     = {170, 200, 240},
	["mcl_core:bedrock"] = {40, 40, 40},
	["mcl_core:cobble"]  = {110, 110, 110},
	["mcl_core:tree"]    = {100, 70, 40},
	["mcl_core:leaves"]  = {60, 130, 50},
	["mcl_core:coalore"] = {70, 70, 70},
	["mcl_core:ironore"] = {180, 150, 120},
	["mcl_core:goldore"] = {200, 180, 60},
	["mcl_core:diamondore"] = {120, 220, 220},
	-- nether
	["mcl_nether:netherrack"] = {90, 30, 30},
	["mcl_nether:glowstone"] = {230, 170, 60},
	["mcl_nether:soul_sand"] = {70, 60, 50},
	["mcl_nether:magma"]  = {180, 80, 30},
	["mcl_nether:basalt"] = {50, 50, 55},
	["mcl_nether:quartz_ore"] = {200, 195, 185},
	-- end
	["mcl_end:end_stone"] = {220, 220, 170},
	["mcl_end:purpur_block"] = {160, 130, 170},
	["mcl_end:obsidian"] = {30, 20, 40},
	-- dimtest (so the test harness has colors too)
	["dimtest:stone"]    = {128, 128, 128},
	["dimtest:dirt"]     = {134, 96, 67},
	["dimtest:grass"]    = {110, 170, 80},
	["dimtest:water"]    = {60, 100, 200},
	["dimtest:sand"]     = {218, 203, 118},
	["dimtest:bedrock"]  = {40, 40, 40},
}

local function keyword_color(name)
	if name == "ignore" then return {255, 0, 255} end
	if name == "air" then return {240, 240, 240} end
	if name:find("water") then return {60, 100, 200} end
	if name:find("lava") or name:find("magma") then return {220, 100, 30} end
	if name:find("leaves") or name:find("grass") or name:find("plant") then return {80, 140, 60} end
	if name:find("tree") or name:find("wood") or name:find("log") then return {100, 70, 40} end
	if name:find("sand") then return {218, 203, 118} end
	if name:find("snow") or name:find("ice") then return {240, 245, 250} end
	if name:find("bedrock") then return {40, 40, 40} end
	if name:find("ore") then return {180, 150, 120} end
	if name:find("netherrack") then return {90, 30, 30} end
	if name:find("end_stone") or name:find("endstone") then return {220, 220, 170} end
	if name:find("stone") or name:find("rock") or name:find("cobble") then return {128, 128, 128} end
	if name:find("dirt") then return {134, 96, 67} end
	return {180, 180, 180}  -- generic grey for unknown
end

function M.node_color(name)
	local c = node_table[name]
	if c then return c end
	return keyword_color(name)
end

-- Biome colors: deterministic hash of the biome NAME to a stable hue.
-- Designed-vs-actual use the SAME name, so they get the SAME color -> diffs pop.
local biome_cache = {}
function M.biome_color(name)
	if biome_cache[name] then return biome_cache[name] end
	-- Simple deterministic hash -> hue, fixed saturation/value.
	local h = 0
	for i = 1, #name do
		h = (h * 31 + string.byte(name, i)) % 360
	end
	local s, v = 0.55, 0.85
	local c = (h / 60) % 6
	local x = v * (1 - math.abs((c % 2) - 1))
	local m = v - x
	local r, g, b
	if     c < 1 then r, g, b = v, x, 0
	elseif c < 2 then r, g, b = x, v, 0
	elseif c < 3 then r, g, b = 0, v, x
	elseif c < 4 then r, g, b = 0, x, v
	elseif c < 5 then r, g, b = x, 0, v
	else              r, g, b = v, 0, x
	end
	local rgb = {math.floor((r + m) * 255), math.floor((g + m) * 255), math.floor((b + m) * 255)}
	biome_cache[name] = rgb
	return rgb
end

return M
