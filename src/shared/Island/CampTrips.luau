--!strict
-- How the merchant and the dogs leave before a storm and come back after it. They live in the hills. At the siren
-- the merchant puts out the fire, packs the stall, shuts the tent, loads the big dog and walks up the trail
-- with the big dog at one side, while the small dog runs around them. After the storm they come down again and unpack. Like CampLife, it only depends on the time, so all
-- screens and the server agree.

local CampLife = require("./CampLife")
local CampPaths = require("./CampPaths")
local CampRoom = require("./CampRoom")
local CampTrail = require("./CampTrail")
local SmallDogTrip = require("./SmallDogTrip")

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
	bigDogFirst: State,
	bigDogPath: Path,
	bigDogWay: number,
	-- The small dog barks at the siren for this long, before it runs.
	barks: number,
	smallDogFirst: State,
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
-- The big dog is never startled: it only looks up for this long at the siren.
local LOOKS_UP = 1.5
-- To its bowl, when the packs are off.
local BIG_DOG_HOME = 4
local SMALL_DOG_HURRY = SmallDogTrip.SPEED
local LEAD_SPEED = CampTrail.SPEED
-- They walk side by side, this far from the middle of the trail.
local MERCHANT_SIDE, BIG_DOG_SIDE = -1.6, 1.8
-- How long the small dog may bark, and the detours it may take, to stay out of the way of the others.
local BARKS = { 0.5, 0.2, 0, 0.8, 1.2, 1.6, 2, 2.5, 3, 4 }
local DETOURS: { Path } =
	{ {}, { { -9.2, 21 } }, { { 0, 21.5 } }, { { -4.8, 15.6 } }, { { 5, 14.5 } }, { { 5, 6.5 } } }
local CLEAR_STEP = 0.05
local CHANGE_SHARE = 0.6

local BIG_DOG_FIRST, SMALL_DOG_FIRST = CampLife.first.bigDog, CampLife.first.smallDog
local ROOM = CampLife.MERCHANT_ROOM - 0.1
local SMALL_ROOM = CampLife.SMALL_DOG_ROOM

local DOUSE: Stop = { activity = "Douse", at = { 2.9, 9.8 }, look = CampLife.FIRE, seconds = 3 }
local LIGHT: Stop = { activity = "Tend", at = { 2.9, 9.8 }, look = CampLife.FIRE, seconds = 3 }
local STALL: Stop = { activity = "Pack", at = { 11.4, 2 }, look = { 14.1, -1.9 }, seconds = 3 }
local TENT: Stop = { activity = "Close", at = { 3.4, 2.9 }, look = { 0, -1 }, seconds = 3 }
-- Where the big dog gets its packs, beside the merchant and ready to go.
local HEEL: Stop = {
	activity = "Look",
	at = CampTrail.spot(0, BIG_DOG_SIDE),
	look = CampTrail.spot(6, BIG_DOG_SIDE),
	seconds = 0,
}
local LOAD: Stop = {
	activity = "Load",
	at = CampTrail.spot(0, MERCHANT_SIDE),
	look = HEEL.at,
	seconds = 3,
}
local LEAVING_JOBS: { Stop } = { DOUSE, STALL, TENT, LOAD }
local CAMP_CHANGES = 3
-- In the same order as CampShape.unpacking.
local ARRIVING_JOBS: { Stop } = { LOAD, TENT, STALL, LIGHT }

local standing, hurry, walker = CampTrail.standing, CampTrail.hurry, CampTrail.walker
local LENGTH = CampTrail.LENGTH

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
		local path = CampPaths.find(from, stop.at, ROOM)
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

-- When they are back at the front of the camp.
local DOWN = LENGTH / LEAD_SPEED
local unpackJobs, unpacked = planJobs(LOAD.at, ARRIVING_JOBS, DOWN, MERCHANT_BUSY)
-- When the big dog is free to go to its bowl.
local UNLOADED = DOWN + LOAD.seconds
local bigDogHome = CampPaths.find(HEEL.at, BIG_DOG_FIRST.at, CampLife.BIG_DOG_ROOM)
local bigDogBack = UNLOADED + CampPaths.length(bigDogHome) / BIG_DOG_HOME
local wayToFirst = CampPaths.find(LIGHT.at, CampLife.first.merchant.at, ROOM)
local wayToBowl = CampPaths.find(SmallDogTrip.start, SMALL_DOG_FIRST.at, SMALL_ROOM)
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
	-- How far they are from the camp.
	local ahead = LENGTH - seconds * LEAD_SPEED
	local merchant: State
	local bigDog: State
	if seconds < DOWN then
		merchant = walker(ahead, MERCHANT_SIDE, false)
	elseif seconds < unpacked then
		merchant = atWork(unpackJobs, seconds, MERCHANT_BUSY)
	else
		merchant = hurry(wayToFirst, seconds - unpacked, MERCHANT_BUSY)
	end
	if seconds < DOWN then
		bigDog = walker(ahead, BIG_DOG_SIDE, false)
	elseif seconds < UNLOADED then
		bigDog = standing(HEEL, "Look", seconds - DOWN)
		-- It still faces the camp.
		bigDog.yaw += 180
	elseif seconds < bigDogBack then
		bigDog = hurry(bigDogHome, seconds - UNLOADED, BIG_DOG_HOME)
	else
		bigDog = standing(BIG_DOG_FIRST, "Look", seconds - bigDogBack)
	end
	local smallDog: State
	if seconds < HUNGRY then
		smallDog = SmallDogTrip.at(ahead, seconds, false)
	elseif (seconds - HUNGRY) * SMALL_DOG_HURRY < CampPaths.length(wayToBowl) then
		smallDog = hurry(wayToBowl, seconds - HUNGRY, SMALL_DOG_HURRY, "Run")
	else
		smallDog = standing(SMALL_DOG_FIRST, "Eat", seconds - HUNGRY)
	end
	return {
		merchant = merchant,
		bigDog = bigDog,
		smallDog = smallDog,
		isGone = false,
		hasPacks = seconds < unpackJobs[1].change,
	}
end

function CampTrips.leaving(plan: Departure, seconds: number): Both
	-- How far they are from the camp.
	local ahead = math.clamp((seconds - plan.offAt) * LEAD_SPEED, 0, LENGTH)
	local isOff = seconds >= plan.offAt
	local bigDog: State
	if isOff then
		bigDog = walker(ahead, BIG_DOG_SIDE, true)
	elseif seconds < LOOKS_UP then
		bigDog = table.clone(plan.bigDogFirst)
		bigDog.activity, bigDog.seconds = "Look", seconds
	elseif (seconds - LOOKS_UP) * BIG_DOG_HURRY < plan.bigDogWay then
		bigDog = hurry(plan.bigDogPath, seconds - LOOKS_UP, BIG_DOG_HURRY)
	else
		bigDog = standing(HEEL, "Look", seconds - LOOKS_UP - plan.bigDogWay / BIG_DOG_HURRY)
	end
	local smallDog: State
	local ran = (seconds - plan.barks) * SMALL_DOG_HURRY
	if ran < 0 then
		smallDog = table.clone(plan.smallDogFirst)
		smallDog.activity, smallDog.seconds = "Bark", seconds
	elseif ran < plan.smallDogWay then
		smallDog = hurry(plan.smallDogPath, seconds - plan.barks, SMALL_DOG_HURRY, "Run")
	else
		smallDog = SmallDogTrip.at(ahead, seconds, true)
	end
	return {
		merchant = if isOff
			then walker(ahead, MERCHANT_SIDE, true)
			else atWork(plan.jobs, seconds, MERCHANT_HURRY),
		bigDog = bigDog,
		smallDog = smallDog,
		isGone = seconds >= plan.goneAt,
		hasPacks = seconds >= plan.loadedAt,
	}
end

-- Whether the small dog gets to its place without running into the others.
local function isClear(plan: Departure): boolean
	for seconds = 0, plan.barks + plan.smallDogWay / SMALL_DOG_HURRY, CLEAR_STEP do
		local now = CampTrips.leaving(plan, seconds)
		if not CampRoom.isFree(now.smallDog, now.merchant, now.bigDog) then
			return false
		end
	end
	return true
end

-- The siren sounds `time` seconds into their day.
function CampTrips.plan(time: number): Departure
	local day = CampLife.day(time)
	local jobs, done = planJobs(day.merchant.at, LEAVING_JOBS, 0, MERCHANT_HURRY)
	local stages: { number } = {}
	for index = 1, CAMP_CHANGES do
		stages[index] = jobs[index].change
	end
	local bigDogPath: Path = CampPaths.find(day.bigDog.at, HEEL.at, CampLife.BIG_DOG_ROOM)
	local plan: Departure = {
		jobs = jobs,
		bigDogFirst = day.bigDog,
		bigDogPath = bigDogPath,
		bigDogWay = CampPaths.length(bigDogPath),
		barks = 0,
		smallDogFirst = day.smallDog,
		smallDogPath = {},
		smallDogWay = 0,
		stages = stages,
		loadedAt = jobs[CAMP_CHANGES + 1].change,
		offAt = done,
		goneAt = done + LENGTH / LEAD_SPEED,
	}
	for _, detour in DETOURS do
		plan.smallDogPath =
			CampPaths.through(day.smallDog.at, detour, SmallDogTrip.start, SMALL_ROOM)
		plan.smallDogWay = CampPaths.length(plan.smallDogPath)
		for _, barks in BARKS do
			plan.barks = barks
			if isClear(plan) then
				return plan
			end
		end
	end
	return plan
end

CampTrips.fadeAt = CampTrail.fadeAt

return CampTrips
