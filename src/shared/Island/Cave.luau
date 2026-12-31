--!strict
-- The shape of the iron cave: a tunnel with a flat floor that widens into rooms.

local Config = require("../Config/Island")
local Shape = require("./Shape")

local Cave = {}

-- The way through the cave, and the tunnel that is closed off.
Cave.paths = { Config.cave.points, Config.cave.closedTunnel }

-- Feet and house pieces sit exactly on the floor, so allow a little below it.
local FLOOR_TOLERANCE = 1

-- The same for one part of the cave.
local function distanceToPath(points: { Config.CavePoint }, x: number, y: number, z: number): number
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

-- Distance to the cave's walls, ceiling or floor. Negative inside. Good for carving, but it also covers
-- the open air in front of the entrance, so use Cave.contains to ask whether a point is in the cave.
function Cave.distanceTo(x: number, y: number, z: number): number
	local nearest = math.huge
	for _, points in Cave.paths do
		nearest = math.min(nearest, distanceToPath(points, x, y, z))
	end
	return nearest
end

-- The height of the cave's floor at a point, or nil if it isn't within 6 studs of `near`.
function Cave.floorAt(x: number, z: number, near: number): number?
	for y = near - 6, near + 6, 0.5 do
		if Cave.distanceTo(x, y, z) <= 0.25 then
			return y
		end
	end
	return nil
end

-- True inside the cave, under the mountain.
function Cave.contains(x: number, y: number, z: number): boolean
	return Cave.distanceTo(x, y, z) < FLOOR_TOLERANCE and y < Shape.heightAt(x, z)
end

return Cave
