--!strict
-- Tests for where things are in the lobby's covered court.

local CourtPlan = require("../src/shared/Lobby/CourtPlan")
local Joining = require("../src/shared/Config/Joining")
local NumberStream = require("../src/shared/Island/NumberStream")

local COUNT = #Joining.queues + 1

return {
	["every circle is on the floor, and they don't touch"] = function()
		for index = 1, COUNT do
			local x = CourtPlan.padX(index, COUNT)
			assert(CourtPlan.isInside(x, -CourtPlan.padDistance, CourtPlan.padSize / 2 + 2))
		end
		assert(CourtPlan.padX(2, COUNT) - CourtPlan.padX(1, COUNT) > CourtPlan.padSize)
	end,

	["the circles are centered on where players arrive"] = function()
		assert(CourtPlan.padX(1, COUNT) == -CourtPlan.padX(COUNT, COUNT))
	end,

	["the tents are on the floor and not on a circle"] = function()
		for _, x in CourtPlan.tentXs do
			assert(CourtPlan.isInside(x, CourtPlan.tentZ, 8))
		end
		assert(-CourtPlan.padDistance - CourtPlan.tentZ > CourtPlan.padSize / 2 + 8)
	end,

	["the roof covers the floor and is highest in the middle"] = function()
		local points = CourtPlan.roof(10)
		assert(#points == 11)
		assert(points[1][1] < CourtPlan.back and points[11][1] > CourtPlan.front)
		assert(points[1][2] == CourtPlan.eavesY and points[11][2] == CourtPlan.eavesY)
		assert(math.abs(points[6][2] - CourtPlan.ridgeY) < 0.001)
	end,

	["no tree stands in the court or through its roof"] = function()
		local trees = CourtPlan.trees(NumberStream.new(27))
		assert(#trees > 0)
		for _, tree in trees do
			assert(not CourtPlan.isInside(tree.x, tree.z, -CourtPlan.overhang - 8 * tree.size))
		end
	end,

	["no grass grows under the floor or its concrete"] = function()
		local bare = CourtPlan.bareGround()
		local x = CourtPlan.halfWidth + CourtPlan.slabEdge
		assert(bare.left <= -x - 4 and bare.right >= x + 4)
		assert(bare.back <= CourtPlan.back - CourtPlan.slabEdge - 4)
		assert(bare.front >= CourtPlan.front + CourtPlan.slabEdge + 4)
		-- Terrain only comes in blocks of 4. Half a block could stay grass.
		for _, side in { bare.left, bare.right, bare.back, bare.front } do
			assert(side % 4 == 0)
		end
	end,
}
