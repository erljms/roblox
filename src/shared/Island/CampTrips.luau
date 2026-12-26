--!strict
-- How the merchant and the pig leave before a storm and come back after it. At the siren the merchant puts out
-- the fire, packs the stall, shuts the tent, and then leads the pig away. Like CampLife, it only depends on
-- the time, so all screens and the server agree.

local CampLife = require("./CampLife")
local CampPaths = require("./CampPaths")

type Both = CampLife.Both
type Path = CampPaths.Path
type State = CampLife.State
type Stop = CampLife.Stop
-- One thing to do before leaving, and the way to it.
type Job = {
	stop: Stop,
	path: Path,
	way: number,
	-- When the merchant sets off, and gets there.
	start: number,
	arrive: number,
}
export type Departure = {
	-- The last one is untying the pig.
	jobs: { Job },
	pigPath: Path,
	pigWay: number,
	-- When the camp changes: the fire is out, the stall is packed, the tent is shut. See CampShape.packing.
	stages: { number },
	-- When the leash is off the post, and when both are out of sight.
	freeAt: number,
	goneAt: number,
}

local CampTrips = {}

local MERCHANT_HURRY = 11
local PIG_HURRY = 7
-- Studs per second when they walk away together.
local LEAD_SPEED = 8.5
-- How far the pig walks behind the merchant.
local LEAD_GAP = 7
local TIE_SECONDS = 1.3

local FIRST, PIG_FIRST = CampLife.first.merchant, CampLife.first.pig

local PACKING: { Stop } = {
	{ activity = "Douse", at = { 2.9, 9.8 }, look = CampLife.FIRE, seconds = 3 },
	{ activity = "Pack", at = { 11.4, 2 }, look = { 14.1, -1.9 }, seconds = 3 },
	{ activity = "Close", at = { 3.4, 2.9 }, look = { 0, -1 }, seconds = 3 },
}
-- How far into each job the camp changes.
local CHANGE_SHARE = 0.6

-- Out of the camp, away from the river. Both end at the same place.
local MERCHANT_EXIT: Path = { FIRST.at, { -9.4, 19 }, { -14, 20.6 }, { -44, 18 } }
local PIG_EXIT: Path = { PIG_FIRST.at, { -20, 14 }, { -44, 18 } }
local MERCHANT_OUT, PIG_OUT = CampPaths.length(MERCHANT_EXIT), CampPaths.length(PIG_EXIT)

CampTrips.ARRIVE_SECONDS = (MERCHANT_OUT + LEAD_GAP) / LEAD_SPEED + TIE_SECONDS

-- With this many studs left to the end of their path outside.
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

local function standing(stop: Stop, activity: CampLife.Activity, seconds: number): State
	return {
		at = stop.at,
		yaw = CampPaths.yaw(stop.at, stop.look),
		activity = activity,
		seconds = seconds,
		walked = 0,
	}
end

local function hurry(path: Path, seconds: number, speed: number): State
	local walked = seconds * speed
	local at, yaw = CampPaths.along(path, walked)
	return { at = at, yaw = yaw, activity = "Walk", seconds = seconds, walked = walked }
end

-- They come back with the pig on its leash, and the merchant ties it to the post. After ARRIVE_SECONDS the
-- normal day starts.
function CampTrips.arriving(seconds: number): Both
	local walked = seconds * LEAD_SPEED
	local merchantLeft = walked
	local pigLeft = walked - LEAD_GAP
	return {
		merchant = if merchantLeft < MERCHANT_OUT
			then onExit(MERCHANT_EXIT, MERCHANT_OUT, merchantLeft, false)
			else standing(FIRST, "Tie", seconds - MERCHANT_OUT / LEAD_SPEED),
		pig = if pigLeft < PIG_OUT
			then onExit(PIG_EXIT, PIG_OUT, pigLeft, false)
			else standing(PIG_FIRST, "Look", seconds - (PIG_OUT + LEAD_GAP) / LEAD_SPEED),
		isTied = merchantLeft >= MERCHANT_OUT,
		isGone = false,
	}
end

-- The siren sounds `time` seconds into their day.
function CampTrips.plan(time: number): Departure
	local day = CampLife.day(time)
	local untie: Stop =
		{ activity = "Tie", at = FIRST.at, look = FIRST.look, seconds = TIE_SECONDS }
	local stops = table.clone(PACKING)
	table.insert(stops, untie)

	local jobs: { Job } = {}
	local stages: { number } = {}
	local from, now = day.merchant.at, 0
	for index, stop in stops do
		local path = CampPaths.find(from, stop.at, CampLife.MERCHANT_ROOM - 0.1)
		local way = CampPaths.length(path)
		local arrive = now + way / MERCHANT_HURRY
		jobs[index] = { stop = stop, path = path, way = way, start = now, arrive = arrive }
		if index <= #PACKING then
			stages[index] = arrive + stop.seconds * CHANGE_SHARE
		end
		from, now = stop.at, arrive + stop.seconds
	end

	local pigPath: Path = { day.pig.at, PIG_FIRST.at }
	local pigWay = CampPaths.length(pigPath)
	local freeAt = math.max(now, pigWay / PIG_HURRY)
	return {
		jobs = jobs,
		pigPath = pigPath,
		pigWay = pigWay,
		stages = stages,
		freeAt = freeAt,
		goneAt = freeAt + (MERCHANT_OUT + LEAD_GAP) / LEAD_SPEED,
	}
end

function CampTrips.leaving(plan: Departure, seconds: number): Both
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

	local job = plan.jobs[1]
	for _, later in plan.jobs do
		if seconds >= later.start then
			job = later
		end
	end
	return {
		merchant = if seconds < job.arrive
			then hurry(job.path, seconds - job.start, MERCHANT_HURRY)
			else standing(job.stop, job.stop.activity, seconds - job.arrive),
		pig = if seconds * PIG_HURRY < plan.pigWay
			then hurry(plan.pigPath, seconds, PIG_HURRY)
			else standing(PIG_FIRST, "Look", seconds - plan.pigWay / PIG_HURRY),
		isTied = true,
		isGone = false,
	}
end

return CampTrips
