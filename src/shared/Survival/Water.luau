--!strict
-- Whether a point is in the sea, river or stream on a calm day. Typhoon knows about the flood. Uses the shape of
-- the island instead of reading the terrain, which is exact and costs almost nothing.

local Shape = require("../Island/Shape")

local Water = {}

function Water.isInCalmWater(x: number, y: number, z: number): boolean
	-- Under the rock that sticks out over the river, the highest ground is that rock.
	local ground = if Shape.isInGorge(x, y, z)
		then Shape.riverFloorAt(x, z)
		else Shape.heightAt(x, z)
	local level = Shape.waterLevelAt(x, z, ground)
	return ground < level and y < level
end

return Water
