--!strict
-- How the merchant and the pig leave before a storm and come back after it. They live in the hills. At the siren
-- the merchant puts out the fire, packs the stall, shuts the tent, loads the pig and leads it up the trail. After
-- the storm they come down again and unpack. Like CampLife, it only depends on the time, so all screens and the
-- server agree.

local CampLife = require("./CampLife")
local CampPaths = require("./CampPaths")
local Config = require("../Config/Island")

type Both = CampLife.Both
type Path = CampPaths.Path
type Spot = CampPaths.Spot
type State = CampLife.State
type Stop = CampLife.Stop
-- One thing to do, and the way to it.
type Job = {
	stop: Stop,
	path: Path,
	way: number,
	-- When the merchant sets off, and gets there.
	start: number,
	arrive: number,
	-- When something changes, halfway through the job.
	change: number,
}
export type Departure = {
	-- The last one is untying the pig.
	jobs: { Job },
	pigPath: Path,
	pigWay: number,
	-- When the camp changes: the fire is out, the stall is packed, the tent is shut. See CampShape.packing.
	stages: { number },
	loadedAt: number,
	-- When the leash is off the post, and when both are out of sight.
	freeAt: number,
	goneAt: number,
}

local CampTrips = {}

local MERCHANT_HURRY = 11
-- Between the jobs when they are back.
local MERCHANT_BUSY = 8
local PIG_HURRY = 7
-- Studs per second when they walk together.
local LEAD_SPEED = 8.5
-- How far the pig walks behind the merchant.
local LEAD_GAP = 7
-- They fade away over this many studs at the end of the trail.
local FADE_STUDS = 10
local CHANGE_SHARE = 0.6

local PIG_FIRST = CampLife.first.pig
local ROOM = CampLife.MERCHANT_ROOM - 0.1

local DOUSE: Stop = { activity = "Douse", at = { 2.9, 9.8 }, look = CampLife.FIRE, seconds = 3 }
local LIGHT: Stop = { activity = "Tend", at = { 2.9, 9.8 }, look = CampLife.FIRE, seconds = 3 }
local STALL: Stop = { activity = "Pack", at = { 11.4, 2 }, look = { 14.1, -1.9 }, seconds = 3 }
local TENT: Stop = { activity = "Close", at = { 3.4, 2.9 }, look = { 0, -1 }, seconds = 3 }
-- Beside the pig, while it stands at its trough.
local LOAD: Stop = { activity = "Load", at = { -16.2, 9.9 }, look = PIG_FIRST.at, seconds = 3 }
local TIE: Stop = { activity = "Tie", at = { -12.6, 20.8 }, look = { -14.8, 18.8 }, seconds = 1.3 }

-- Between the tents and the pig. The paths only know what stands still, so without this the merchant would walk
-- through the pig's tail.
local BEHIND_PIG: Spot = { -11, 5.8 }

local LEAVING_JOBS: { Stop } = { DOUSE, STALL, TENT, LOAD, TIE }
local CAMP_CHANGES = 3
-- In the same order as CampShape.unpacking.
local ARRIVING_JOBS: { Stop } = { LOAD, TENT, STALL, LIGHT }

-- The trail in the places of the camp, whose front points along the x of the island.
local TRAIL: Path = {}
for index, place in Config.shop.trail do
	TRAIL[index] = { Config.shop.z - place.z, place.x - Config.shop.x }
end
local HIDING = TRAIL[#TRAIL]

-- Around the front of the camp to the trail.
local function wayOut(first: Path): Path
	return table.move(TRAIL, 1, #TRAIL, #first + 1, first)
end
local MERCHANT_EXIT = wayOut({ TIE.at, { -6, 23.2 }, { 10, 24.6 } })
-- Wide around the merchant at the post.
local PIG_EXIT = wayOut({
	PIG_FIRST.at,
	{ -16.2, 12.6 },
	{ -19.8, 17 },
	{ -18.6, 23.6 },
	{ -12.5, 26.4 },
	{ 0, 27 },
})
local MERCHANT_OUT, PIG_OUT = CampPaths.length(MERCHANT_EXIT), CampPaths.length(PIG_EXIT)
-- Whoever has the longest way starts first, so the pig ends up right behind the merchant.
local LONGEST = math.max(MERCHANT_OUT, PIG_OUT - LEAD_GAP)

-- With this many studs left to the end of the trail.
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

local function findWay(from: Spot, stop: Stop): Path
	local passesPig = (stop == LOAD and from ~= TIE.at) or from == LOAD.at and stop ~= TIE
	if not passesPig then
		return CampPaths.find(from, stop.at, ROOM)
	end
	local path = CampPaths.find(from, BEHIND_PIG, ROOM)
	local rest = CampPaths.find(BEHIND_PIG, stop.at, ROOM)
	return table.move(rest, 2, #rest, #path + 1, path)
end

-- Plans jobs one after the other. Also returns when the last one is done.
local function planJobs(
	from: Spot,
	stops: { Stop },
	start: number,
	speed: number
): ({ Job }, number)
	local jobs: { Job } = {}
	local now = start
	for index, stop in stops do
		local path = findWay(from, stop)
		local way = CampPaths.length(path)
		local arrive = now + way / speed
		jobs[index] = {
			stop = stop,
			path = path,
			way = way,
			start = now,
			arrive = arrive,
			change = arrive + stop.seconds * CHANGE_SHARE,
		}
		from, now = stop.at, arrive + stop.seconds
	end
	return jobs, now
end

local function atWork(jobs: { Job }, seconds: number, speed: number): State
	local job = jobs[1]
	for _, later in jobs do
		if seconds >= later.start then
			job = later
		end
	end
	return if seconds < job.arrive
		then hurry(job.path, seconds - job.start, speed)
		else standing(job.stop, job.stop.activity, seconds - job.arrive)
end

-- When the pig is at its trough, and tied to its post.
local PIG_BACK = (PIG_OUT + LEAD_GAP) / LEAD_SPEED
local TIED = PIG_BACK + TIE.seconds
local unpackJobs, unpacked = planJobs(TIE.at, ARRIVING_JOBS, TIED, MERCHANT_BUSY)
local wayToFirst = CampPaths.find(LIGHT.at, CampLife.first.merchant.at, ROOM)

-- From the hills until the shop is open and the normal day starts.
CampTrips.ARRIVE_SECONDS = unpacked + CampPaths.length(wayToFirst) / MERCHANT_BUSY
-- When each of CampShape.unpacking begins, after they set off from the hills.
CampTrips.unpackStages = {} :: { number }
for index, job in unpackJobs do
	CampTrips.unpackStages[index] = job.change
end

function CampTrips.arriving(seconds: number): Both
	local walked = seconds * LEAD_SPEED
	local merchant: State
	if walked < MERCHANT_OUT then
		merchant = onExit(MERCHANT_EXIT, MERCHANT_OUT, walked, false)
	elseif seconds < TIED then
		merchant = standing(TIE, "Tie", seconds - MERCHANT_OUT / LEAD_SPEED)
	elseif seconds < unpacked then
		merchant = atWork(unpackJobs, seconds, MERCHANT_BUSY)
	else
		merchant = hurry(wayToFirst, seconds - unpacked, MERCHANT_BUSY)
	end
	return {
		merchant = merchant,
		pig = if seconds < PIG_BACK
			then onExit(PIG_EXIT, PIG_OUT, math.max(walked - LEAD_GAP, 0), false)
			else standing(PIG_FIRST, PIG_FIRST.activity, seconds - PIG_BACK),
		isTied = seconds >= TIED,
		isGone = false,
		hasPacks = seconds < unpackJobs[1].change,
	}
end

-- The siren sounds `time` seconds into their day.
function CampTrips.plan(time: number): Departure
	local day = CampLife.day(time)
	local jobs, done = planJobs(day.merchant.at, LEAVING_JOBS, 0, MERCHANT_HURRY)
	local stages: { number } = {}
	for index = 1, CAMP_CHANGES do
		stages[index] = jobs[index].change
	end
	local pigPath: Path = { day.pig.at, PIG_FIRST.at }
	local pigWay = CampPaths.length(pigPath)
	local freeAt = math.max(done, pigWay / PIG_HURRY)
	return {
		jobs = jobs,
		pigPath = pigPath,
		pigWay = pigWay,
		stages = stages,
		loadedAt = jobs[CAMP_CHANGES + 1].change,
		freeAt = freeAt,
		goneAt = freeAt + (LONGEST + LEAD_GAP) / LEAD_SPEED,
	}
end

function CampTrips.leaving(plan: Departure, seconds: number): Both
	local hasPacks = seconds >= plan.loadedAt
	if seconds >= plan.freeAt then
		local left = LONGEST - (seconds - plan.freeAt) * LEAD_SPEED
		return {
			-- The merchant waits until the pig has come around.
			merchant = if left > MERCHANT_OUT
				then standing(TIE, "Look", seconds - plan.freeAt)
				else onExit(MERCHANT_EXIT, MERCHANT_OUT, left, true),
			pig = onExit(PIG_EXIT, PIG_OUT, math.min(PIG_OUT, left + LEAD_GAP), true),
			isTied = false,
			isGone = seconds >= plan.goneAt,
			hasPacks = hasPacks,
		}
	end
	return {
		merchant = atWork(plan.jobs, seconds, MERCHANT_HURRY),
		pig = if seconds * PIG_HURRY < plan.pigWay
			then hurry(plan.pigPath, seconds, PIG_HURRY)
			else standing(PIG_FIRST, "Look", seconds - plan.pigWay / PIG_HURRY),
		isTied = true,
		isGone = false,
		hasPacks = hasPacks,
	}
end

-- How see-through someone is at this place: 1 is invisible.
function CampTrips.fadeAt(at: Spot): number
	return math.clamp(1 - CampPaths.distance(at, HIDING) / FADE_STUDS, 0, 1)
end

return CampTrips
