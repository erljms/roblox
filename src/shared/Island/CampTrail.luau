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

-- The trail in the places of the camp, whose front points along the x of the island.
local TRAIL: Path = {}
for index, place in Config.shop.trail do
	TRAIL[index] = { Config.shop.z - place.z, place.x - Config.shop.x }
end
local HIDING = TRAIL[#TRAIL]

-- Around the front of the camp to the trail.
function CampTrail.wayOut(first: Path): Path
	return table.move(TRAIL, 1, #TRAIL, #first + 1, first)
end

-- With this many studs left to the end of the trail.
function CampTrail.onExit(
	path: Path,
	long: number,
	left: number,
	isLeaving: boolean,
	moves: CampLife.Activity?
): State
	local walked = math.clamp(long - left, 0, long)
	local at, yaw = CampPaths.along(path, walked)
	-- So their legs don't move backwards on the way to the camp.
	local done = if isLeaving then walked else left
	return {
		at = at,
		yaw = if isLeaving then yaw else yaw + 180,
		activity = moves or "Walk",
		-- Goes on while they walk, for a tail that wags.
		seconds = done / CampTrail.SPEED,
		walked = done,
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
	return math.clamp(1 - CampPaths.distance(at, HIDING) / FADE_STUDS, 0, 1)
end

return CampTrail
