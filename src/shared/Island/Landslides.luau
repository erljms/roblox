--!strict
-- Where long rain can bring a landslide: the marked areas, and the slope between low ground and the hills.
-- That slope has weak wind and little flood, so without this danger it would be the best place to live.

local Config = require("../Config/Island")
local Shape = require("./Shape")

local Landslides = {}

-- These slide without a house too. The slope only slides under houses.
function Landslides.isInMarkedArea(x: number, z: number): boolean
	local half = Config.landslides.size / 2
	for _, area in Config.landslides.areas do
		if math.abs(x - area.x) <= half and math.abs(z - area.z) <= half then
			return true
		end
	end
	return false
end

-- Takes the ground's height and slope there, for callers that already have them, because they are slow.
function Landslides.isRisk(x: number, z: number, height: number, slope: number): boolean
	local lowSlope = Config.landslides.lowSlope
	local onLowSlope = height > lowSlope.minY
		and height <= lowSlope.maxY
		and slope > lowSlope.minSlope
	return onLowSlope or Landslides.isInMarkedArea(x, z)
end

-- Goes by the ground, so a house on tall posts over the slope is at risk too.
function Landslides.isRiskAt(x: number, z: number): boolean
	return Landslides.isRisk(x, z, Shape.heightAt(x, z), Shape.slopeAt(x, z))
end

return Landslides
