--!strict
-- Finds places along the river by how far they are from the waterfall, so foam can float down it.

local Config = require("../Config/Island")
local Shape = require("./Shape")

local RiverFlow = {}

local path = Config.river.path

local function lengthOf(index: number): number
	local from, to = path[index], path[index + 1]
	return Shape.distance(from.x, from.z, to.x, to.z)
end

-- From the pool to the sea.
function RiverFlow.length(): number
	local total = 0
	for index = 1, #path - 1 do
		total += lengthOf(index)
	end
	return total
end

-- The point `along` studs from the pool and `side` studs from the middle, and the direction of the water.
function RiverFlow.pointAt(along: number, side: number): (number, number, number, number)
	local left = math.max(along, 0)
	for index = 1, #path - 1 do
		local length = lengthOf(index)
		if left <= length or index == #path - 1 then
			local from, to = path[index], path[index + 1]
			local flowX, flowZ = (to.x - from.x) / length, (to.z - from.z) / length
			local share = math.min(left, length)
			return from.x + flowX * share - flowZ * side,
				from.z + flowZ * share + flowX * side,
				flowX,
				flowZ
		end
		left -= length
	end
	error("The river has no path")
end

-- How far along the river the point nearest to (x, z) is.
function RiverFlow.nearest(x: number, z: number): number
	local best, bestDistance = 0, math.huge
	local before = 0
	for index = 1, #path - 1 do
		local length = lengthOf(index)
		local fromX, fromZ, flowX, flowZ = RiverFlow.pointAt(before + 0.001, 0)
		local along = math.clamp((x - fromX) * flowX + (z - fromZ) * flowZ, 0, length)
		local distance = Shape.distance(x, z, fromX + flowX * along, fromZ + flowZ * along)
		if distance < bestDistance then
			best, bestDistance = before + along, distance
		end
		before += length
	end
	return best
end

return RiverFlow
