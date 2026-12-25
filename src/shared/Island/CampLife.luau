--!strict
-- What the merchant and the pig do in the shop camp, and where. It only depends on the time, so every player
-- sees the same thing without the server sending anything. Places are { x, z } in the camp: see CampParts.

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
export type Both = { merchant: State, pig: State, isTied: boolean, isGone: boolean }

-- `sit` is the place on the log, a step away from where the path ends.
type Stop = { activity: Activity, at: Spot, look: Spot, seconds: number, sit: Spot? }
type Part = { start: number, finish: number, path: Path?, stop: Stop, walked: number }
type Plan = { parts: { Part }, seconds: number }

local CampLife = {}

local MERCHANT_SPEED = 6
local MERCHANT_HURRY = 11
local PIG_SPEED = 2.6
local PIG_HURRY = 7
-- Studs per second when they walk away together.
local LEAD_SPEED = 8
-- How far the pig walks behind the merchant.
local LEAD_GAP = 4.5
local TIE_SECONDS = 1.3
local SIT_SECONDS = 0.7
-- They need this much room beside them.
CampLife.MERCHANT_ROOM = 1.1
CampLife.PIG_ROOM = 1.4

local FIRE: Spot = { -1, 11 }

local MERCHANT_STOPS: { Stop } = {
	-- The first has to be beside the post: they come back there after a storm.
	{ activity = "Feed", at = { -9.7, 16.2 }, look = CampSpots.trough, seconds = 7 },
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
	{ activity = "Eat", at = { -14.7, 16.2 }, look = CampSpots.trough, seconds = 11 },
	{ activity = "Sniff", at = { -12.6, 12.2 }, look = { -10, 9 }, seconds = 6 },
	{ activity = "Look", at = { -15.6, 10.8 }, look = { -8, 4 }, seconds = 5 },
	{ activity = "Sniff", at = { -17.4, 12.6 }, look = { -20, 15 }, seconds = 6 },
	{ activity = "Nap", at = { -16, 14.2 }, look = { -10, 11 }, seconds = 17 },
	{ activity = "Look", at = { -15.4, 19 }, look = { -12, 26 }, seconds = 5 },
	{ activity = "Sniff", at = { -13, 13.4 }, look = { -9, 14 }, seconds = 5 },
}
-- The first one is fixed, because the merchant brings the food.
local EAT_SECONDS = PIG_STOPS[1].seconds

-- Out of the camp, away from the river. Both end at the same place.
local MERCHANT_EXIT: Path = { MERCHANT_STOPS[1].at, { -9, 20 }, { -14, 21.4 }, { -44, 18 } }
local PIG_EXIT: Path = { PIG_STOPS[1].at, { -17.6, 19 }, { -44, 18 } }
local MERCHANT_OUT, PIG_OUT = CampPaths.length(MERCHANT_EXIT), CampPaths.length(PIG_EXIT)

CampLife.ARRIVE_SECONDS = (MERCHANT_OUT + LEAD_GAP) / LEAD_SPEED + TIE_SECONDS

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
	}
end

-- On the way out or in, with this many studs left to the end of their path outside.
local function onExit(path: Path, long: number, left: number, isLeaving: boolean): State
	local walked = math.clamp(long - left, 0, long)
	local at, yaw = CampPaths.along(path, walked)
	return {
		at = at,
		yaw = if isLeaving then yaw else yaw + 180,
		activity = "Walk",
		seconds = 0,
		walked = walked,
	}
end

local function standing(stop: Stop, activity: Activity, seconds: number): State
	return {
		at = stop.at,
		yaw = CampPaths.yaw(stop.at, stop.look),
		activity = activity,
		seconds = seconds,
		walked = 0,
	}
end

-- They come back with the pig on its leash, and the merchant ties it to the post. After ARRIVE_SECONDS the
-- normal day starts.
function CampLife.arriving(seconds: number): Both
	local walked = seconds * LEAD_SPEED
	local merchantLeft = walked
	local pigLeft = walked - LEAD_GAP
	return {
		merchant = if merchantLeft < MERCHANT_OUT
			then onExit(MERCHANT_EXIT, MERCHANT_OUT, merchantLeft, false)
			else standing(MERCHANT_STOPS[1], "Tie", seconds - MERCHANT_OUT / LEAD_SPEED),
		pig = if pigLeft < PIG_OUT
			then onExit(PIG_EXIT, PIG_OUT, pigLeft, false)
			else standing(PIG_STOPS[1], "Look", seconds - (PIG_OUT + LEAD_GAP) / LEAD_SPEED),
		isTied = merchantLeft >= MERCHANT_OUT,
		isGone = false,
	}
end

export type Departure = {
	merchantPath: Path,
	merchantWay: number,
	pigPath: Path,
	pigWay: number,
	-- When the leash is off the post, and when both are out of sight.
	freeAt: number,
	goneAt: number,
}

-- The siren sounds `time` seconds into their day: the merchant hurries to the post and leads the pig away.
function CampLife.plan(time: number): Departure
	local now = CampLife.day(time)
	local merchantPath =
		CampPaths.find(now.merchant.at, MERCHANT_STOPS[1].at, CampLife.MERCHANT_ROOM - 0.1)
	local pigPath: Path = { now.pig.at, PIG_STOPS[1].at }
	local merchantWay, pigWay = CampPaths.length(merchantPath), CampPaths.length(pigPath)
	local freeAt = math.max(merchantWay / MERCHANT_HURRY + TIE_SECONDS, pigWay / PIG_HURRY)
	return {
		merchantPath = merchantPath,
		merchantWay = merchantWay,
		pigPath = pigPath,
		pigWay = pigWay,
		freeAt = freeAt,
		goneAt = freeAt + (MERCHANT_OUT + LEAD_GAP) / LEAD_SPEED,
	}
end

function CampLife.leaving(plan: Departure, seconds: number): Both
	local led = (seconds - plan.freeAt) * LEAD_SPEED
	if led >= 0 then
		local merchantLeft = MERCHANT_OUT - led
		return {
			merchant = onExit(MERCHANT_EXIT, MERCHANT_OUT, merchantLeft, true),
			-- The pig waits until the merchant is far enough ahead.
			pig = onExit(PIG_EXIT, PIG_OUT, math.min(PIG_OUT, merchantLeft + LEAD_GAP), true),
			isTied = false,
			isGone = seconds >= plan.goneAt,
		}
	end

	local function hurry(path: Path, way: number, speed: number): State
		local walked = seconds * speed
		local at, yaw = CampPaths.along(path, walked)
		return { at = at, yaw = yaw, activity = "Walk", seconds = seconds, walked = walked }
	end
	return {
		merchant = if seconds * MERCHANT_HURRY < plan.merchantWay
			then hurry(plan.merchantPath, plan.merchantWay, MERCHANT_HURRY)
			else standing(
				MERCHANT_STOPS[1],
				"Tie",
				seconds - plan.merchantWay / MERCHANT_HURRY
			),
		pig = if seconds * PIG_HURRY < plan.pigWay
			then hurry(plan.pigPath, plan.pigWay, PIG_HURRY)
			else standing(PIG_STOPS[1], "Look", seconds - plan.pigWay / PIG_HURRY),
		isTied = true,
		isGone = false,
	}
end

return CampLife
