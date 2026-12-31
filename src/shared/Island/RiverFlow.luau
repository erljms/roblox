--!strict
-- Finds places along the river, or the stream above the waterfall, by how far they are from its start, so
-- foam can float down it.

local Config = require("../Config/Island")
local Look = require("../Config/Scenery")
local Shape = require("./Shape")

local RiverFlow = {}

type Path = { Config.Place }

RiverFlow.river = Config.river.path

-- The stream is listed from the waterfall up, and water flows down.
local stream: Path = {}
for index = #Config.stream.path, 1, -1 do
	table.insert(stream, Config.stream.path[index])
end
RiverFlow.stream = stream

local function lengthOf(path: Path, index: number): number
	local from, to = path[index], path[index + 1]
	return Shape.distance(from.x, from.z, to.x, to.z)
end

-- From its start to its end.
function RiverFlow.length(path: Path): number
	local total = 0
	for index = 1, #path - 1 do
		total += lengthOf(path, index)
	end
	return total
end

-- The point `along` studs from the start and `side` studs from the middle, and the direction of the water.
function RiverFlow.pointAt(
	path: Path,
	along: number,
	side: number
): (number, number, number, number)
	local left = math.max(along, 0)
	for index = 1, #path - 1 do
		local length = lengthOf(path, index)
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

-- How far along the water the point nearest to (x, z) is.
function RiverFlow.nearest(path: Path, x: number, z: number): number
	local best, bestDistance = 0, math.huge
	local before = 0
	for index = 1, #path - 1 do
		local length = lengthOf(path, index)
		local fromX, fromZ, flowX, flowZ = RiverFlow.pointAt(path, before + 0.001, 0)
		local along = math.clamp((x - fromX) * flowX + (z - fromZ) * flowZ, 0, length)
		local distance = Shape.distance(x, z, fromX + flowX * along, fromZ + flowZ * along)
		if distance < bestDistance then
			best, bestDistance = before + along, distance
		end
		before += length
	end
	return best
end

-- How many times as fast as normal the water is, `along` studs from the start. It rushes toward the edge of the
-- cliff and away from where it lands.
function RiverFlow.speedAt(path: Path, along: number): number
	local rule = Look.river
	local isStream = path == stream
	local fromFall = if isStream then RiverFlow.length(path) - along else along
	local fade = if isStream then rule.streamFallFade else rule.fallFade
	return 1 + (rule.fallSpeed - 1) * math.exp(-math.max(fromFall, 0) / fade)
end

return RiverFlow
