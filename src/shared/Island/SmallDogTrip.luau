--!strict
-- The small dog on the trail to the hills: it waits for the merchant and the big dog, runs ahead of them, and runs
-- around them. It only depends on the time. See CampTrips.

local CampLife = require("./CampLife")
local CampPaths = require("./CampPaths")
local CampTrail = require("./CampTrail")

type Path = CampPaths.Path
type Spot = CampPaths.Spot
type State = CampLife.State
type Stop = CampLife.Stop

local SmallDogTrip = {}

SmallDogTrip.SPEED = 12
-- How far the small dog runs ahead, and how far beside the trail when it runs around them.
local AHEAD, WIDE = 7.5, 5.8
-- It runs further ahead and lets them come closer again.
local SWAY_STUDS, SWAY_SECONDS = 1, 2.6
-- Between these places on the trail it runs around them.
local ROUNDS, ROUNDS_FROM, ROUNDS_TO = 2, 28, 205
-- Where the small dog gets on the trail.
local JOIN = 19
local LOOK_AHEAD = 0.1
-- Makes its round a bit square, to stay clear of the big dog's nose and tail.
local CORNERS = 1.3

-- Where the small dog waits for the others.
local WAIT: Stop = { activity = "Sit", at = { 6, 19.8 }, look = { -7, 22 }, seconds = 0 }
-- What it does while it waits, over and over.
local WAITING: { { activity: CampLife.Activity, seconds: number } } = {
	{ activity = "Bark", seconds = 3 },
	{ activity = "Sit", seconds = 4 },
	{ activity = "Play", seconds = 2.5 },
}

SmallDogTrip.start = WAIT.at

local WAY_TO_TRAIL: Path = { WAIT.at, (CampTrail.spot(JOIN, 0)) }
local WAY_TO_TRAIL_LONG = CampPaths.length(WAY_TO_TRAIL)

local waitSeconds = 0
for _, part in WAITING do
	waitSeconds += part.seconds
end

local function waiting(seconds: number): State
	local now = seconds % waitSeconds
	for _, part in WAITING do
		if now < part.seconds then
			return CampTrail.standing(WAIT, part.activity, now)
		end
		now -= part.seconds
	end
	return CampTrail.standing(WAIT, "Sit", 0)
end

-- Where the small dog runs when the others are this far along the trail, or nil while it waits for them.
local function roundsAt(ahead: number, seconds: number): Spot?
	local share = math.clamp((ahead - ROUNDS_FROM) / (ROUNDS_TO - ROUNDS_FROM), 0, 1)
	-- Starts and stops slowly.
	local angle = share * share * (3 - 2 * share) * ROUNDS * 2 * math.pi
	local sway = math.sin(seconds / SWAY_SECONDS * 2 * math.pi) * SWAY_STUDS
	local place = ahead + math.cos(angle) * (AHEAD + sway)
	if place >= JOIN then
		return (CampTrail.spot(place, math.clamp(math.sin(angle) * CORNERS, -1, 1) * WIDE))
	end
	local walked = WAY_TO_TRAIL_LONG - (JOIN - place)
	return if walked > 0 then (CampPaths.along(WAY_TO_TRAIL, walked)) else nil
end

-- `ahead` is how far the others are from the camp.
function SmallDogTrip.at(ahead: number, seconds: number, isLeaving: boolean): State
	local at = roundsAt(ahead, seconds)
	if at == nil then
		return waiting(seconds)
	end
	-- It looks where it will be a moment later.
	local step = CampTrail.SPEED * LOOK_AHEAD * if isLeaving then 1 else -1
	local soon = roundsAt(ahead + step, seconds + LOOK_AHEAD) or WAIT.at
	return {
		at = at,
		yaw = CampPaths.yaw(at, soon),
		activity = "Run",
		seconds = seconds,
		walked = seconds * SmallDogTrip.SPEED,
	}
end

return SmallDogTrip
