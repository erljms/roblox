--!strict
-- What the merchant and the two dogs do in the shop camp, and where. It only depends on the time, so every player
-- sees the same thing without the server sending anything. Places are { x, z } in the camp: see CampParts.
-- How they leave and come back is in CampTrips.

local CampPaths = require("./CampPaths")
local CampSpots = require("./CampSpots")

type Spot = CampPaths.Spot
type Path = CampPaths.Path

export type Activity =
	"Walk"
	| "Feed"
	| "Sweep"
	| "Greet"
	| "Arrange"
	| "Check"
	| "Tend"
	| "Sit"
	-- Around a storm: pours water on the fire, packs or unpacks the stall, shuts or opens the tent, and loads
	-- or unloads the big dog.
	| "Douse"
	| "Pack"
	| "Close"
	| "Load"
	-- The dogs. They also sit.
	| "Run"
	| "Eat"
	| "Sniff"
	| "Look"
	| "Rest"
	| "Nap"
	| "Bark"
	| "Play"
-- `seconds` is how long they have been doing it, and `walked` how far they have walked, for their steps.
export type State = {
	at: Spot,
	yaw: number,
	activity: Activity,
	seconds: number,
	walked: number,
}
export type Both = {
	merchant: State,
	bigDog: State,
	smallDog: State,
	isGone: boolean,
	-- The big dog carries the packs with the tents.
	hasPacks: boolean,
}

-- `sit` is the place on the log, a step away from where the path ends.
-- `via` are places to pass on the way to the next stop.
export type Stop = {
	activity: Activity,
	at: Spot,
	look: Spot,
	seconds: number,
	sit: Spot?,
	via: Path?,
}
type Part = { start: number, finish: number, path: Path?, stop: Stop, walked: number }
-- `moves` is how they go from stop to stop.
type Plan = { parts: { Part }, seconds: number, speed: number, moves: Activity }

local CampLife = {}

local MERCHANT_SPEED = 6
-- The big one is never in a hurry, and the small one always is.
local BIG_DOG_SPEED, SMALL_DOG_SPEED = 2.8, 9
local SIT_SECONDS = 0.7
-- They need this much room beside them.
CampLife.MERCHANT_ROOM = 1.1
CampLife.BIG_DOG_ROOM = 1.7
CampLife.SMALL_DOG_ROOM = 0.8

CampLife.FIRE = { -1, 11 } :: Spot
local FIRE = CampLife.FIRE

local MERCHANT_STOPS: { Stop } = {
	-- The first has to be beside the bowls: they come back there after a storm.
	{ activity = "Feed", at = { -9.2, 16.2 }, look = CampSpots.bigBowl, seconds = 7 },
	{ activity = "Sweep", at = { -4.6, 4.5 }, look = { 0, 7 }, seconds = 8 },
	{ activity = "Greet", at = { 3.4, 2.9 }, look = { 6, 20 }, seconds = 6 },
	{ activity = "Arrange", at = { 11.4, 2 }, look = { 14.1, -1.9 }, seconds = 7 },
	{ activity = "Arrange", at = { 15.4, 4.7 }, look = { 18, 0.8 }, seconds = 7 },
	{ activity = "Check", at = { 12.6, 10.7 }, look = { 11.6, 13.4 }, seconds = 6 },
	{ activity = "Tend", at = { 2.9, 9.8 }, look = FIRE, seconds = 7 },
	{ activity = "Sit", at = { -1, 16.1 }, look = FIRE, seconds = 11, sit = { -1.2, 18 } },
}

-- The seconds of the dogs are only shares: they always get back to their food when the merchant does.
local BIG_DOG_STOPS: { Stop } = {
	{ activity = "Eat", at = { -11.8, 12.7 }, look = CampSpots.bigBowl, seconds = 10 },
	{ activity = "Sit", at = { -15, 13 }, look = { -6, 24 }, seconds = 8 },
	{ activity = "Rest", at = { -15, 13 }, look = { -6, 17 }, seconds = 9 },
	{ activity = "Nap", at = { -15, 13 }, look = { -6, 17 }, seconds = 24 },
	{ activity = "Rest", at = { -15, 13 }, look = { -6, 17 }, seconds = 5 },
	{ activity = "Look", at = { -14.5, 10.5 }, look = { -8, 6 }, seconds = 4 },
}

-- Twice around the campfire, inside the logs.
local LAPS: Path = {}
for index = 1, 16 do
	local angle = math.rad(40 - index * 45)
	LAPS[index] = { FIRE[1] + math.cos(angle) * 4.5, FIRE[2] + math.sin(angle) * 4.5 }
end

local SMALL_DOG_STOPS: { Stop } = {
	{ activity = "Eat", at = { -14.8, 18.6 }, look = CampSpots.smallBowl, seconds = 6 },
	{ activity = "Play", at = { -7.5, 20.5 }, look = { -14, 14 }, seconds = 2.5 },
	{ activity = "Sniff", at = { 2, 22.5 }, look = { 6, 22 }, seconds = 2 },
	{ activity = "Bark", at = { 7.5, 19.5 }, look = { 12, 26 }, seconds = 2.5 },
	{ activity = "Play", at = { 3, 14.5 }, look = { 3.4, 3 }, seconds = 1.5, via = LAPS },
	{ activity = "Sit", at = { 6.4, 16 }, look = { 9, 4 }, seconds = 4 },
	{ activity = "Sniff", at = { -3, 22 }, look = { -8, 23 }, seconds = 2 },
	{ activity = "Bark", at = { -9, 20.5 }, look = { -14.5, 14 }, seconds = 2.5 },
	{ activity = "Sniff", at = { 8.5, 21 }, look = { 11, 21 }, seconds = 2 },
	{ activity = "Play", at = { 1, 22.5 }, look = { 3, 10 }, seconds = 2 },
	{ activity = "Sit", at = { -5.5, 20 }, look = { -1, 18 }, seconds = 4 },
}

-- Where their day starts, and where they leave from.
CampLife.first = {
	merchant = MERCHANT_STOPS[1],
	bigDog = BIG_DOG_STOPS[1],
	smallDog = SMALL_DOG_STOPS[1],
}

-- From one stop to the next, through the places of `via`.
local function wayFrom(stop: Stop, to: Spot, room: number): Path
	local path: Path = { stop.at }
	local from = stop.at
	for _, spot in stop.via or {} do
		table.insert(path, spot)
		from = spot
	end
	local rest = CampPaths.find(from, to, room)
	return table.move(rest, 2, #rest, #path + 1, path)
end

local function makePlan(
	stops: { Stop },
	speed: number,
	moves: Activity,
	room: number,
	total: number?
): Plan
	local paths, walking = {}, 0
	for index, stop in stops do
		local path = wayFrom(stop, stops[index % #stops + 1].at, room)
		paths[index] = path
		walking += CampPaths.length(path) / speed
	end
	local stretch = 1
	if total then
		local resting = 0
		for index = 2, #stops do
			resting += stops[index].seconds
		end
		stretch = (total - walking - stops[1].seconds) / resting
	end

	local parts: { Part } = {}
	local now, walked = 0, 0
	for index, stop in stops do
		local rest = now + stop.seconds * if index == 1 then 1 else stretch
		table.insert(parts, { start = now, finish = rest, stop = stop, walked = walked })
		local long = CampPaths.length(paths[index])
		now = rest + long / speed
		table.insert(
			parts,
			{ start = rest, finish = now, path = paths[index], stop = stop, walked = walked }
		)
		walked += long
	end
	return { parts = parts, seconds = now, speed = speed, moves = moves }
end

local merchantPlan = makePlan(MERCHANT_STOPS, MERCHANT_SPEED, "Walk", CampLife.MERCHANT_ROOM)
local total = merchantPlan.seconds
local bigDogPlan = makePlan(BIG_DOG_STOPS, BIG_DOG_SPEED, "Walk", CampLife.BIG_DOG_ROOM, total)
local smallDogPlan =
	makePlan(SMALL_DOG_STOPS, SMALL_DOG_SPEED, "Run", CampLife.SMALL_DOG_ROOM, total)

-- After this many seconds they start again.
CampLife.LOOP_SECONDS = merchantPlan.seconds

local function stateIn(plan: Plan, time: number): State
	local now, speed = time % plan.seconds, plan.speed
	for _, part in plan.parts do
		if now < part.finish then
			local seconds = now - part.start
			local path, stop = part.path, part.stop
			if path then
				local at, yaw = CampPaths.along(path, seconds * speed)
				return {
					at = at,
					yaw = yaw,
					activity = plan.moves,
					seconds = seconds,
					walked = part.walked + seconds * speed,
				}
			end
			local at, sit = stop.at, stop.sit
			if sit then
				local left = part.finish - part.start - seconds
				local share = math.clamp(math.min(seconds, left) / SIT_SECONDS, 0, 1)
				at = { at[1] + (sit[1] - at[1]) * share, at[2] + (sit[2] - at[2]) * share }
			end
			return {
				at = at,
				yaw = CampPaths.yaw(stop.at, stop.look),
				activity = stop.activity,
				seconds = seconds,
				walked = part.walked,
			}
		end
	end
	-- Only when rounding puts `now` right at the end.
	return stateIn(plan, 0)
end

-- A normal day, `time` seconds after they arrived.
function CampLife.day(time: number): Both
	return {
		merchant = stateIn(merchantPlan, time),
		bigDog = stateIn(bigDogPlan, time),
		smallDog = stateIn(smallDogPlan, time),
		isGone = false,
		hasPacks = false,
	}
end

return CampLife
