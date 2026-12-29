--!strict
-- What the merchant's lost dog does: it barks where it hides until somebody finds it, is happy, and runs home to
-- the camp. Like CampLife, it only depends on the time, so all screens agree. Places are { x, z } in the camp.

local CampLife = require("./CampLife")
local CampPaths = require("./CampPaths")
local Config = require("../Config/LostDog")

type Path = CampPaths.Path
type Spot = CampPaths.Spot
type State = CampLife.State

-- "Away" is with nobody: before the merchant has noticed, or in a storm.
export type Status = "Home" | "Away" | "Missing" | "Running"
export type Homecoming = {
	path: Path,
	length: number,
	-- After it was found, when it is one of the camp again.
	seconds: number,
	-- What it does there then.
	last: State,
}

local LostDogLife = {}

-- What it does while it waits, over and over.
local WAITING: { { activity: CampLife.Activity, seconds: number } } = {
	{ activity = "Bark", seconds = 2.25 },
	{ activity = "Look", seconds = 2.5 },
	{ activity = "Bark", seconds = 3 },
	{ activity = "Sit", seconds = 3.5 },
	{ activity = "Bark", seconds = 1.5 },
	{ activity = "Sniff", seconds = 3 },
}
local MOVES: { [string]: boolean } = { Walk = true, Run = true }
local ROOM = CampLife.SMALL_DOG_ROOM
local STEP = 0.5
-- The small dog stands still far more often than this.
local LONGEST_WAIT = 120

local waitSeconds = 0
for _, part in WAITING do
	waitSeconds += part.seconds
end

-- After how many floods it goes missing is up to chance, and each of the first few is as likely as the others.
-- `before` is how many floods this match had already, and `roll` is a random number from 0 to 1.
function LostDogLife.goesMissing(before: number, roll: number): boolean
	return before >= Config.floods or roll < 1 / (Config.floods - before)
end

-- Times are in seconds of the server. `homeSeconds` is Homecoming.seconds, and `leftAt` the last siren.
function LostDogLife.status(
	lostAt: number?,
	foundAt: number?,
	homeSeconds: number,
	leftAt: number?,
	now: number
): Status
	if lostAt == nil then
		return "Home"
	end
	local homeAt = if foundAt then foundAt + homeSeconds else math.huge
	if leftAt then
		-- It never misses the walk to the hills if it was home, and never comes to an empty camp.
		return if homeAt <= leftAt then "Home" else "Away"
	elseif foundAt then
		return if now >= homeAt then "Home" else "Running"
	end
	return if now < lostAt then "Away" else "Missing"
end

local function atSpot(way: Path, activity: CampLife.Activity, seconds: number): State
	local at = way[#way]
	return {
		at = at,
		-- It looks back the way it came.
		yaw = CampPaths.yaw(at, way[#way - 1]),
		activity = activity,
		seconds = seconds,
		walked = 0,
	}
end

function LostDogLife.missing(way: Path, seconds: number): State
	local now = seconds % waitSeconds
	for _, part in WAITING do
		if now < part.seconds then
			return atSpot(way, part.activity, now)
		end
		now -= part.seconds
	end
	return atSpot(way, "Sit", 0)
end

-- `dayTime` is how many seconds the camp's day had lasted when it was found.
function LostDogLife.homecoming(way: Path, dayTime: number): Homecoming
	local back: Path = {}
	for index = #way, 1, -1 do
		table.insert(back, way[index])
	end
	local toCamp = CampPaths.length(back)
	local soonest = Config.joySeconds + toCamp / Config.homeSpeed
	local result: Homecoming? = nil
	-- It has to arrive where the small dog of the camp stands still, or it would jump there.
	for seconds = soonest, soonest + LONGEST_WAIT, STEP do
		local state = CampLife.day(math.max(dayTime + seconds, 0)).smallDog
		if MOVES[state.activity] then
			continue
		end
		local path = CampPaths.through(way[1], {}, state.at, ROOM)
		local length = toCamp + CampPaths.length(path)
		local whole = table.move(path, 2, #path, #back + 1, table.clone(back))
		result = { path = whole, length = length, seconds = seconds, last = state }
		if Config.joySeconds + length / Config.homeSpeed <= seconds then
			break
		end
	end
	return result
		or {
			path = back,
			length = toCamp,
			seconds = soonest,
			last = atSpot(way, "Sit", 0),
		}
end

function LostDogLife.running(home: Homecoming, seconds: number): State
	local path = home.path
	if seconds < Config.joySeconds then
		return {
			at = path[1],
			yaw = CampPaths.yaw(path[1], path[2]),
			activity = "Play",
			seconds = seconds,
			walked = 0,
		}
	end
	local walked = (seconds - Config.joySeconds) * Config.homeSpeed
	if walked >= home.length then
		return {
			at = home.last.at,
			yaw = home.last.yaw,
			activity = "Sit",
			seconds = seconds,
			walked = 0,
		}
	end
	local at, yaw = CampPaths.along(path, walked)
	return { at = at, yaw = yaw, activity = "Run", seconds = seconds, walked = walked }
end

-- Every print of its paws: { x, z } in the camp, and which way it points.
function LostDogLife.prints(way: Path): { { at: Spot, yaw: number } }
	local rule = Config.prints
	local prints = {}
	local side = 1
	for walked = rule.step, CampPaths.length(way) - rule.endBefore, rule.step do
		local at, yaw = CampPaths.along(way, walked)
		local turn = math.rad(yaw)
		table.insert(prints, {
			at = {
				at[1] + math.cos(turn) * rule.side * side,
				at[2] - math.sin(turn) * rule.side * side,
			},
			yaw = yaw,
		})
		side = -side
	end
	return prints
end

return LostDogLife
