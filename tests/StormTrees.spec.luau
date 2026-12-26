--!strict

local StormTrees = require("../src/shared/Island/StormTrees")
local TreePlants = require("../src/shared/Island/TreePlants")

local function leavesOf(model: any): number
	local total = 0
	for _, piece in model do
		if piece.material == "Grass" then
			total += piece.size[1] * piece.size[2] * piece.size[3]
		end
	end
	return total
end

return {
	["every tree has a damaged look with fewer leaves, and a branch"] = function()
		for kind in TreePlants.trunks do
			local before = leavesOf(TreePlants.models[kind])
			local after = leavesOf(StormTrees.torn[kind])
			assert(after < before * 0.95, `{kind} looks the same`)
			assert(after > before * 0.5, `{kind} lost too much`)
			assert(#StormTrees.branches[kind] > 1, `{kind} has no branch`)
		end
	end,

	["the trunk of a damaged tree stays"] = function()
		for kind in TreePlants.trunks do
			for _, piece in TreePlants.models[kind] do
				if piece.shape == "Cylinder" then
					local isThere = false
					for _, other in StormTrees.torn[kind] do
						isThere = isThere or (other.shape == "Cylinder" and other.y == piece.y)
					end
					assert(isThere, kind)
				end
			end
		end
	end,

	["every piece has a material, so wood and leaves can be joined"] = function()
		for _, models in { StormTrees.torn, StormTrees.branches } do
			for kind, model in models do
				for _, piece in model do
					assert(piece.material == "Wood" or piece.material == "Grass", kind)
				end
			end
		end
	end,

	["a trunk tells which tree it is at any size"] = function()
		for kind, trunk in TreePlants.trunks do
			for _, scale in { 0.6, 1, 1.7 } do
				assert(StormTrees.kindOf(trunk.width * scale, trunk.height * scale) == kind)
			end
		end
		assert(StormTrees.kindOf(3.8, 2.6) == nil, "a rock is no tree")
	end,
}
