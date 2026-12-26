--!strict
-- How the merchant and the dogs leave before a storm and come back after it. They live in the hills. At the siren
-- the merchant puts out the fire, packs the stall, shuts the tent, loads the big dog and walks up the trail with
-- both dogs. After the storm they come down again and unpack. Like CampLife, it only depends on the time, so all
-- screens and the server agree.

local CampLife = require("./CampLife")
local CampPaths = require("./CampPaths")
local CampTrail = require("./CampTrail")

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
	-- The last one is loading the big dog.
	jobs: { Job },
	bigDogPath: Path,
	bigDogWay: number,
	smallDogPath: Path,
	smallDogWay: number,
	-- When the camp changes: the fire is out, the stall is packed, the tent is shut. See CampShape.packing.
	stages: { number },
	loadedAt: number,
	-- When they set off, and when all are out of sight.
	offAt: number,
	goneAt: number,
}

local CampTrips = {}

local MERCHANT_HURRY = 11
-- Between the jobs when they are back.
local MERCHANT_BUSY = 8
local BIG_DOG_HURRY = 6
local SMALL_DOG_HURRY = 12
local LEAD_SPEED = CampTrail.SPEED
-- How far the big dog walks behind the merchant, and how far the small one runs ahead.
local BEHIND, AHEAD = 8, 7
-- The small dog runs further ahead and lets them come closer again.
local SWAY_STUDS, SWAY_SECONDS = 1.5, 2.6
local CHANGE_SHARE = 0.6

local BIG_DOG_FIRST, SMALL_DOG_FIRST = CampLife.first.bigDog, CampLife.first.smallDog
local ROOM = CampLife.MERCHANT_ROOM - 0.1
local SMALL_ROOM = CampLife.SMALL_DOG_ROOM

local DOUSE: Stop = { activity = "Douse", at = { 2.9, 9.8 }, look = CampLife.FIRE, seconds = 3 }
local LIGHT: Stop = { activity = "Tend", at = { 2.9, 9.8 }, look = CampLife.FIRE, seconds = 3 }
local STALL: Stop = { activity = "Pack", at = { 11.4, 2 }, look = { 14.1, -1.9 }, seconds = 3 }
local TENT: Stop = { activity = "Close", at = { 3.4, 2.9 }, look = { 0, -1 }, seconds = 3 }
-- Beside the big dog, while it stands at its bowl.
local LOAD: Stop = { activity = "Load", at = { -15.4, 11.2 }, look = BIG_DOG_FIRST.at, seconds = 3 }
-- Where the merchant lets the big dog walk past to its bowl.
local LET_PASS: Stop = { activity = "Look", at = { -8, 19.6 }, look = { -16, 18 }, seconds = 0 }
-- Where the small dog waits for the others.
local WAIT: Stop = { activity = "Sit", at = { 3.4, 19.8 }, look = { -8, 15 }, seconds = 0 }
-- What it does while it waits, over and over.
local WAITING: { { activity: CampLife.Activity, seconds: number } } = {
	{ activity = "Bark", seconds = 3 },
	{ activity = "Sit", seconds = 4 },
	{ activity = "Play", seconds = 2.5 },
}

-- Between the tents and the big dog. The paths only know what stands still, so without this the merchant would
-- walk through its tail.
local BEHIND_DOG: Spot = { -13.4, 7.8 }
-- And around its bowl.
local BEFORE_DOG: Spot = { -16.6, 17.6 }

local LEAVING_JOBS: { Stop } = { DOUSE, STALL, TENT, LOAD }
local CAMP_CHANGES = 3
-- In the same order as CampShape.unpacking.
local ARRIVING_JOBS: { Stop } = { LOAD, TENT, STALL, LIGHT }

local onExit, standing, hurry, wayOut =
	CampTrail.onExit, CampTrail.standing, CampTrail.hurry, CampTrail.wayOut

local MERCHANT_EXIT =
	wayOut({ LOAD.at, { -17.4, 14.6 }, { -14.5, 20.4 }, { -6, 23.2 }, { 10, 24.6 } })
local MERCHANT_RETURN = wayOut({ LET_PASS.at, { -5, 23 }, { 10, 24.6 } })
local BIG_DOG_EXIT = wayOut({
	BIG_DOG_FIRST.at,
	{ -14.6, 13.4 },
	{ -17, 16 },
	{ -14.5, 20.8 },
	{ -6, 23.4 },
	{ 10, 24.6 },
})
local SMALL_DOG_EXIT = wayOut({ WAIT.at, { 10, 24.6 } })
local MERCHANT_OUT, MERCHANT_BACK =
	CampPaths.length(MERCHANT_EXIT), CampPaths.length(MERCHANT_RETURN)
local BIG_DOG_OUT, SMALL_DOG_OUT = CampPaths.length(BIG_DOG_EXIT), CampPaths.length(SMALL_DOG_EXIT)

local waitSeconds = 0
for _, part in WAITING do
	waitSeconds += part.seconds
end

local function waiting(seconds: number): State
	local now = seconds % waitSeconds
	for _, part in WAITING do
		if now < part.seconds then
			return standing(WAIT, part.activity, now)
		end
		now -= part.seconds
	end
	return standing(WAIT, "Sit", 0)
end

-- The small dog in front of the others on the trail, or still waiting for them. `left` is how far the merchant
-- has to go to its end.
local function smallDogAt(left: number, seconds: number, isLeaving: boolean): State
	local sway = math.sin(seconds / SWAY_SECONDS * 2 * math.pi) * SWAY_STUDS
	local ahead = if isLeaving then left - AHEAD - sway else left + AHEAD + sway
	if ahead >= SMALL_DOG_OUT then
		return waiting(seconds)
	end
	return onExit(SMALL_DOG_EXIT, SMALL_DOG_OUT, ahead, isLeaving, "Run")
end

local function findWay(from: Spot, stop: Stop): Path
	local via: Spot? = nil
	if from == LET_PASS.at then
		via = BEFORE_DOG
	elseif from == LOAD.at or stop == LOAD then
		via = BEHIND_DOG
	end
	if via == nil then
		return CampPaths.find(from, stop.at, ROOM)
	end
	local path = CampPaths.find(from, via, ROOM)
	local rest = CampPaths.find(via, stop.at, ROOM)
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

-- When the big dog is at its bowl.
local DOG_BACK = (BIG_DOG_OUT + BEHIND) / LEAD_SPEED
local unpackJobs, unpacked = planJobs(LET_PASS.at, ARRIVING_JOBS, DOG_BACK, MERCHANT_BUSY)
local wayToFirst = CampPaths.find(LIGHT.at, CampLife.first.merchant.at, ROOM)
local wayToBowl = CampPaths.find(WAIT.at, SMALL_DOG_FIRST.at, SMALL_ROOM)
-- The small dog runs to its food when the fire is lit.
local HUNGRY = unpacked - 1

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
	if walked < MERCHANT_BACK then
		merchant = onExit(MERCHANT_RETURN, MERCHANT_BACK, walked, false)
	elseif seconds < DOG_BACK then
		merchant = standing(LET_PASS, "Look", seconds - MERCHANT_BACK / LEAD_SPEED)
	elseif seconds < unpacked then
		merchant = atWork(unpackJobs, seconds, MERCHANT_BUSY)
	else
		merchant = hurry(wayToFirst, seconds - unpacked, MERCHANT_BUSY)
	end
	local smallDog: State
	if seconds < HUNGRY then
		smallDog = smallDogAt(walked, seconds, false)
	elseif (seconds - HUNGRY) * SMALL_DOG_HURRY < CampPaths.length(wayToBowl) then
		smallDog = hurry(wayToBowl, seconds - HUNGRY, SMALL_DOG_HURRY, "Run")
	else
		smallDog = standing(SMALL_DOG_FIRST, "Eat", seconds - HUNGRY)
	end
	return {
		merchant = merchant,
		bigDog = if seconds < DOG_BACK
			then onExit(BIG_DOG_EXIT, BIG_DOG_OUT, math.max(walked - BEHIND, 0), false)
			else standing(BIG_DOG_FIRST, "Look", seconds - DOG_BACK),
		smallDog = smallDog,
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
	local bigDogPath: Path = CampPaths.find(day.bigDog.at, BIG_DOG_FIRST.at, CampLife.BIG_DOG_ROOM)
	local smallDogPath = CampPaths.find(day.smallDog.at, WAIT.at, SMALL_ROOM)
	return {
		jobs = jobs,
		bigDogPath = bigDogPath,
		bigDogWay = CampPaths.length(bigDogPath),
		smallDogPath = smallDogPath,
		smallDogWay = CampPaths.length(smallDogPath),
		stages = stages,
		loadedAt = jobs[CAMP_CHANGES + 1].change,
		offAt = done,
		goneAt = done + (MERCHANT_OUT + BEHIND) / LEAD_SPEED,
	}
end

function CampTrips.leaving(plan: Departure, seconds: number): Both
	-- How far the merchant still has to go.
	local left = MERCHANT_OUT - math.max(seconds - plan.offAt, 0) * LEAD_SPEED
	local isOff = seconds >= plan.offAt
	local bigDog: State
	if isOff then
		bigDog = onExit(BIG_DOG_EXIT, BIG_DOG_OUT, math.min(BIG_DOG_OUT, left + BEHIND), true)
	elseif seconds * BIG_DOG_HURRY < plan.bigDogWay then
		bigDog = hurry(plan.bigDogPath, seconds, BIG_DOG_HURRY)
	else
		bigDog = standing(BIG_DOG_FIRST, "Look", seconds - plan.bigDogWay / BIG_DOG_HURRY)
	end
	return {
		merchant = if isOff
			then onExit(MERCHANT_EXIT, MERCHANT_OUT, left, true)
			else atWork(plan.jobs, seconds, MERCHANT_HURRY),
		bigDog = bigDog,
		smallDog = if seconds * SMALL_DOG_HURRY < plan.smallDogWay
			then hurry(plan.smallDogPath, seconds, SMALL_DOG_HURRY, "Run")
			else smallDogAt(left, seconds, true),
		isGone = seconds >= plan.goneAt,
		hasPacks = seconds >= plan.loadedAt,
	}
end

CampTrips.fadeAt = CampTrail.fadeAt

return CampTrips
