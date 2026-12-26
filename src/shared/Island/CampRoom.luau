--!strict
-- Whether the small dog has room between the merchant, the big dog and the things in the camp. The big dog and the merchant keep to their
-- ways, and the small dog waits until it can pass: see CampTrips.

local CampLife = require("./CampLife")
local CampPaths = require("./CampPaths")

type Spot = CampPaths.Spot
type State = CampLife.State

local CampRoom = {}

-- From the middle of each dog to its nose and its tail.
local BIG_NOSE, BIG_TAIL = 3.55, -3
local SMALL_NOSE, SMALL_TAIL = 1.65, -1.1
-- To the middle line of the big dog, whose bags stick out, and to the merchant.
local BIG_DOG_ROOM, MERCHANT_ROOM = 1.65, 1.05
local STEP = 0.25

local function ahead(state: State, studs: number): Spot
	local yaw = math.rad(state.yaw)
	return { state.at[1] + math.sin(yaw) * studs, state.at[2] + math.cos(yaw) * studs }
end

function CampRoom.isFree(smallDog: State, merchant: State, bigDog: State): boolean
	if CampPaths.room(ahead(smallDog, SMALL_NOSE)) <= 0 then
		return false
	end
	for small = SMALL_TAIL, SMALL_NOSE, STEP do
		local spot = ahead(smallDog, small)
		if CampPaths.distance(spot, merchant.at) < MERCHANT_ROOM then
			return false
		end
		for big = BIG_TAIL, BIG_NOSE, STEP do
			if CampPaths.distance(spot, ahead(bigDog, big)) < BIG_DOG_ROOM then
				return false
			end
		end
	end
	return true
end

return CampRoom
