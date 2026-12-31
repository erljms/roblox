--!strict
-- Finds places on the beach, near a direction from the middle of the island. Plain math, so it can be tested.

local Island = require("../Config/Island")
local Shape = require("../Island/Shape")
local Shipwreck = require("../Island/Shipwreck")

export type Spot = { x: number, y: number, z: number }

local BeachSpots = {}

local TRIES = 12
-- The river's mouth is no beach.
local RIVER_GAP = 60

-- The point this far inland from the shore in one direction. Negative is in the sea.
function BeachSpots.at(angle: number, inland: number): (number, number)
	local alongX, alongZ = math.cos(angle), math.sin(angle)
	local radius = Island.coast.radius - inland
	-- The shore curves so gently that this is exact after a few steps.
	for _ = 1, 3 do
		radius += Shape.distanceInland(alongX * radius, alongZ * radius) - inland
	end
	return alongX * radius, alongZ * radius
end

function BeachSpots.isBeach(x: number, z: number): boolean
	return Shape.distanceToRiver(x, z) > RIVER_GAP and not Shipwreck.isNear(x, z)
end

-- A place at most `spread` studs along the beach from there. `random` returns 0 to 1.
function BeachSpots.pick(
	angle: number,
	spread: number,
	inland: { number },
	random: () -> number
): Spot?
	for _ = 1, TRIES do
		local turn = (random() * 2 - 1) * spread / Island.coast.radius
		local x, z = BeachSpots.at(angle + turn, inland[1] + (inland[2] - inland[1]) * random())
		if BeachSpots.isBeach(x, z) then
			return { x = x, y = Shape.heightAt(x, z), z = z }
		end
	end
	return nil
end

return BeachSpots
