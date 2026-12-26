--!strict
-- The trail between the shop camp and the hills, and how someone walks along it. CampTrips uses this for the
-- merchant and both dogs.

local CampLife = require("./CampLife")
local CampPaths = require("./CampPaths")
local Config = require("../Config/Island")

type Path = CampPaths.Path
type Spot = CampPaths.Spot
type State = CampLife.State
type Stop = CampLife.Stop

local CampTrail = {}

-- Studs per second when they walk together.
CampTrail.SPEED = 8.5
-- They fade away over this many studs at the end of the trail.
local FADE_STUDS = 10
-- And are gone this close to it, because they walk beside its middle.
local GONE_STUDS = 2.5
local BEND = 4

-- The trail in the places of the camp, whose front points along the x of the island. It starts at the front of
-- the camp.
local TRAIL: Path = { { -7, 22.3 }, { 10, 23.4 } }
for _, place in Config.shop.trail do
	table.insert(TRAIL, { Config.shop.z - place.z, place.x - Config.shop.x })
end
local HIDING = TRAIL[#TRAIL]
CampTrail.LENGTH = CampPaths.length(TRAIL)

-- `ahead` is from the start of the trail, and `side` from its middle. Seen while leaving, right is above 0.
function CampTrail.spot(ahead: number, side: number): (Spot, number)
	-- The way it bends over a few studs, so nobody beside the middle jumps in a corner.
	local before = CampPaths.along(TRAIL, math.max(ahead, 0) - BEND)
	local after = CampPaths.along(TRAIL, math.min(ahead, CampTrail.LENGTH) + BEND)
	local yaw = CampPaths.yaw(before, after)
	local at = CampPaths.along(TRAIL, ahead)
	local turn = math.rad(yaw)
	return { at[1] - math.cos(turn) * side, at[2] + math.sin(turn) * side }, yaw
end

-- Someone who walks along the trail, this far from its start.
function CampTrail.walker(ahead: number, side: number, isLeaving: boolean): State
	local at, yaw = CampTrail.spot(ahead, side)
	-- So their legs don't move backwards on the way to the camp.
	local walked = if isLeaving then ahead else CampTrail.LENGTH - ahead
	return {
		at = at,
		yaw = if isLeaving then yaw else yaw + 180,
		activity = "Walk",
		-- Goes on while they walk, for a tail that wags.
		seconds = walked / CampTrail.SPEED,
		walked = walked,
	}
end

function CampTrail.standing(stop: Stop, activity: CampLife.Activity, seconds: number): State
	return {
		at = stop.at,
		yaw = CampPaths.yaw(stop.at, stop.look),
		activity = activity,
		seconds = seconds,
		walked = 0,
	}
end

-- Along a path that starts now.
function CampTrail.hurry(
	path: Path,
	seconds: number,
	speed: number,
	moves: CampLife.Activity?
): State
	local walked = seconds * speed
	local at, yaw = CampPaths.along(path, walked)
	return { at = at, yaw = yaw, activity = moves or "Walk", seconds = seconds, walked = walked }
end

-- How see-through someone is at this place: 1 is invisible.
function CampTrail.fadeAt(at: Spot): number
	return math.clamp(1 - (CampPaths.distance(at, HIDING) - GONE_STUDS) / FADE_STUDS, 0, 1)
end

return CampTrail
