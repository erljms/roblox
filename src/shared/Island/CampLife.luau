--!strict
-- What the merchant and the pig do in the shop camp, and where. It only depends on the time, so every player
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
	| "Tie"
	-- Around a storm: pours water on the fire, packs or unpacks the stall, shuts or opens the tent, and loads
	-- or unloads the pig.
	| "Douse"
	| "Pack"
	| "Close"
	| "Load"
	| "Eat"
	| "Sniff"
	| "Look"
	| "Nap"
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
	pig: State,
	isTied: boolean,
	isGone: boolean,
	-- The pig carries the packs with the tents.
	hasPacks: boolean,
}

-- `sit` is the place on the log, a step away from where the path ends.
export type Stop = { activity: Activity, at: Spot, look: Spot, seconds: number, sit: Spot? }
type Part = { start: number, finish: number, path: Path?, stop: Stop, walked: number }
type Plan = { parts: { Part }, seconds: number }

local CampLife = {}

local MERCHANT_SPEED = 6
local PIG_SPEED = 3.2
local SIT_SECONDS = 0.7
-- They need this much room beside them.
CampLife.MERCHANT_ROOM = 1.1
CampLife.PIG_ROOM = 2.4

CampLife.FIRE = { -1, 11 } :: Spot
local FIRE = CampLife.FIRE

local MERCHANT_STOPS: { Stop } = {
	-- The first has to be beside the post: they come back there after a storm.
	{ activity = "Feed", at = { -9.2, 16.2 }, look = CampSpots.trough, seconds = 7 },
	{ activity = "Sweep", at = { -4.6, 4.5 }, look = { 0, 7 }, seconds = 8 },
	{ activity = "Greet", at = { 3.4, 2.9 }, look = { 6, 20 }, seconds = 6 },
	{ activity = "Arrange", at = { 11.4, 2 }, look = { 14.1, -1.9 }, seconds = 7 },
	{ activity = "Arrange", at = { 15.4, 4.7 }, look = { 18, 0.8 }, seconds = 7 },
	{ activity = "Check", at = { 12.6, 10.7 }, look = { 11.6, 13.4 }, seconds = 6 },
	{ activity = "Tend", at = { 2.9, 9.8 }, look = FIRE, seconds = 7 },
	{ activity = "Sit", at = { -1, 16.1 }, look = FIRE, seconds = 11, sit = { -1.2, 18 } },
}

-- Its seconds are only shares: the pig always gets back to its food when the merchant does.
local PIG_STOPS: { Stop } = {
	{ activity = "Eat", at = { -11.6, 11.7 }, look = CampSpots.trough, seconds = 11 },
	{ activity = "Sniff", at = { -14.5, 13.5 }, look = { -20, 13.5 }, seconds = 6 },
	{ activity = "Look", at = { -16, 13 }, look = { -12, 30 }, seconds = 5 },
	{ activity = "Nap", at = { -15.2, 13.6 }, look = { -9, 9.5 }, seconds = 17 },
	{ activity = "Sniff", at = { -13.2, 12.5 }, look = { -9, 10.5 }, seconds = 6 },
	{ activity = "Look", at = { -13, 8.5 }, look = { -8, 2 }, seconds = 5 },
}

-- Where their day starts, and where they leave from.
CampLife.first = { merchant = MERCHANT_STOPS[1], pig = PIG_STOPS[1] }

local function makePlan(stops: { Stop }, speed: number, room: number, total: number?): Plan
	local paths, walking = {}, 0
	for index, stop in stops do
		local path = CampPaths.find(stop.at, stops[index % #stops + 1].at, room)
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
	return { parts = parts, seconds = now }
end

local merchantPlan = makePlan(MERCHANT_STOPS, MERCHANT_SPEED, CampLife.MERCHANT_ROOM)
local pigPlan = makePlan(PIG_STOPS, PIG_SPEED, CampLife.PIG_ROOM, merchantPlan.seconds)

-- After this many seconds they start again.
CampLife.LOOP_SECONDS = merchantPlan.seconds

local function stateIn(plan: Plan, time: number, speed: number): State
	local now = time % plan.seconds
	for _, part in plan.parts do
		if now < part.finish then
			local seconds = now - part.start
			local path, stop = part.path, part.stop
			if path then
				local at, yaw = CampPaths.along(path, seconds * speed)
				return {
					at = at,
					yaw = yaw,
					activity = "Walk",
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
	return stateIn(plan, 0, speed)
end

-- A normal day, `time` seconds after they arrived.
function CampLife.day(time: number): Both
	return {
		merchant = stateIn(merchantPlan, time, MERCHANT_SPEED),
		pig = stateIn(pigPlan, time, PIG_SPEED),
		isTied = true,
		isGone = false,
		hasPacks = false,
	}
end

return CampLife
