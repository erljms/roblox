--!strict
-- The shape of the iron cave: a tunnel with a flat floor that widens into rooms.

local Config = require("../Config/Island")
local Shape = require("./Shape")

local Cave = {}

-- Feet and house pieces sit exactly on the floor, so allow a little below it.
local FLOOR_TOLERANCE = 1

-- Distance to the cave's walls, ceiling or floor. Negative inside. Good for carving, but it also covers
-- the open air in front of the entrance, so use Cave.contains to ask whether a point is in the cave.
function Cave.distanceTo(x: number, y: number, z: number): number
	local points = Config.cave.points
	local nearest = math.huge
	for index = 1, #points - 1 do
		local from, to = points[index], points[index + 1]
		local alongX, alongZ = to.x - from.x, to.z - from.z
		local share = ((x - from.x) * alongX + (z - from.z) * alongZ)
			/ (alongX * alongX + alongZ * alongZ)
		share = math.clamp(share, 0, 1)

		local floor = from.floor + (to.floor - from.floor) * share
		local radius = from.radius + (to.radius - from.radius) * share
		local flat = Shape.distance(x, z, from.x + alongX * share, from.z + alongZ * share)
		local up = y - (floor + Config.cave.centerHeight)
		local distance = math.max(math.sqrt(flat * flat + up * up) - radius, floor - y)
		nearest = math.min(nearest, distance)
	end
	return nearest
end

-- True inside the cave, under the mountain.
function Cave.contains(x: number, y: number, z: number): boolean
	return Cave.distanceTo(x, y, z) < FLOOR_TOLERANCE and y < Shape.heightAt(x, z)
end

return Cave
