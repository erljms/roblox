--!strict
-- Where the shipwreck lies: on the beach, halfway between two groups of spawns.

local Config = require("../Config/Island")
local Shape = require("./Shape")
local Spawns = require("./Spawns")

-- The middle of the ship is on the waterline. Its bow points up the beach, along bowX, bowZ.
export type Place = { x: number, z: number, bowX: number, bowZ: number }

local Shipwreck = {}

local saved: Place? = nil

-- The point on the waterline in one direction from the middle of the island.
local function shorePoint(directionX: number, directionZ: number): (number, number)
	local near, far = 0, Config.coast.radius + Config.coast.wobble * 2
	for _ = 1, 20 do
		local middle = (near + far) / 2
		if Shape.distanceInland(directionX * middle, directionZ * middle) > 0 then
			near = middle
		else
			far = middle
		end
	end
	return directionX * near, directionZ * near
end

function Shipwreck.place(): Place
	if saved then
		return saved
	end
	local rule = Config.shipwreck
	local wanted = math.atan2(rule.near.z, rule.near.x)
	local centers = Spawns.groupCenters()
	local bestX, bestZ, bestTurn = 0, 0, math.huge
	for index, center in centers do
		local following = centers[index % #centers + 1]
		local x, z = center.x + following.x, center.z + following.z
		local turn = math.abs((math.atan2(z, x) - wanted + math.pi) % (2 * math.pi) - math.pi)
		if turn < bestTurn then
			bestX, bestZ, bestTurn = x, z, turn
		end
	end

	local length = math.sqrt(bestX * bestX + bestZ * bestZ)
	local outX, outZ = bestX / length, bestZ / length
	local x, z = shorePoint(outX, outZ)
	local turn = math.rad(rule.turn)
	local place = {
		x = x,
		z = z,
		bowX = -outX * math.cos(turn) + outZ * math.sin(turn),
		bowZ = -outZ * math.cos(turn) - outX * math.sin(turn),
	}
	saved = place
	return place
end

-- True close to the wreck, where nothing else may stand.
function Shipwreck.isNear(x: number, z: number): boolean
	local place = Shipwreck.place()
	return Shape.distance(x, z, place.x, place.z) < Config.shipwreck.radius
end

return Shipwreck
