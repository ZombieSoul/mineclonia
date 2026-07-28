minetest.register_chatcommand("dim_info", {
	description = "Dump current dimension info",
	func = function(name)
		local player = minetest.get_player_by_name(name)
		if not player then return false, "no player" end
		local dim = player:get_dimension()
		local pos = vector.round(player:get_pos())
		minetest.log("action", "[DDBG] dim=" .. dim .. " pos=" .. minetest.pos_to_string(pos))
		for dy = 3, -3, -1 do
			local npos = {x=pos.x, y=pos.y+dy, z=pos.z}
			local node = minetest.get_node(npos, dim)
			minetest.log("action", "[DDBG] y+"..dy.." ("..npos.y.."): "..node.name.." p1="..tostring(node.param1))
		end
		return true, "dim="..dim.." pos="..minetest.pos_to_string(pos).." (check log)"
	end,
})
