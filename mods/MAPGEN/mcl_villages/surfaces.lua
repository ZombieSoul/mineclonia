-- Ground a village may be founded on.
--
-- This is the list upstream's generator accepts for the centre of a village
-- (surface_mat in const.lua, filled by grundstellungen). The density engine
-- decides the village site while the chunk is generated, in the mapgen Lua
-- state where mcl_villages is not loaded, so the list lives in this
-- stateless file: density_mapgen reads it for the village zone's
-- surface_nodes and for the dispatch gate. verify_village.lua checks that it
-- still equals mcl_villages.surface_mat.
return {
	"mcl_core:dirt_with_grass",
	"mcl_core:dirt_with_grass_snow",
	"mcl_core:podzol",
	"mcl_core:sand",
	"mcl_core:redsand",
	"mcl_colorblocks:hardened_clay",
	"mcl_colorblocks:hardened_clay_orange",
	"mcl_colorblocks:hardened_clay_red",
	"mcl_colorblocks:hardened_clay_white",
	"mcl_core:andesite",
	"mcl_core:coarse_dirt",
	"mcl_core:diorite",
	"mcl_core:dirt",
	"mcl_core:granite",
	"mcl_core:grass_path",
	"mcl_core:sandstone",
	"mcl_core:sandstonesmooth",
	"mcl_core:sandstonesmooth2",
	"mcl_core:stone",
	"mcl_core:stone_with_coal",
	"mcl_core:stone_with_iron",
}
