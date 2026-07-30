mcl_trees = {}
mcl_trees.woods = {}

local modpath = core.get_modpath(core.get_current_modname())

dofile(modpath.."/functions.lua")
dofile(modpath.."/api.lua")
dofile(modpath.."/abms.lua")

-- lg_register.lua (tree feature registration for mcl_levelgen) is skipped:
-- the density-function mapgen system handles tree placement natively.
-- Tree features will be registered as feature_zones in density_mapgen.
