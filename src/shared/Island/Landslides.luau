--!strict
-- Where long rain can bring a landslide: the marked areas, and the slope between low ground and the hills.
-- That slope has weak wind and little flood, so without this danger it would be the best place to live.

local Config = require("../Config/Island")
local Shape = require("./Shape")

local Landslides = {}

local function isInMarkedArea(x: number, z: number): boolean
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
	return onLowSlope or isInMarkedArea(x, z)
end

-- Goes by the ground, so a house on tall posts over the slope is at risk too.
function Landslides.isRiskAt(x: number, z: number): boolean
	return Landslides.isRisk(x, z, Shape.heightAt(x, z), Shape.slopeAt(x, z))
end

-- Places for warning signs halfway up the slope, all the way around the hills.
function Landslides.signSpots(): { Config.Place }
	local mountain = Config.mountain
	local lowSlope = Config.landslides.lowSlope
	local spots: { Config.Place } = {}
	for index = 1, lowSlope.signs do
		local angle = index / lowSlope.signs * 2 * math.pi
		local alongX, alongZ = math.cos(angle), math.sin(angle)
		-- Walk in from outside the hills to where the ground is halfway up.
		for distance = lowSlope.searchFrom, lowSlope.searchTo, -1 do
			local x, z = mountain.x + alongX * distance, mountain.z + alongZ * distance
			if Shape.heightAt(x, z) >= (lowSlope.minY + lowSlope.maxY) / 2 then
				-- Where the river cuts through, there is a rock wall here instead of the slope.
				if Landslides.isRiskAt(x, z) then
					table.insert(spots, { x = x, z = z })
				end
				break
			end
		end
	end
	return spots
end

return Landslides
