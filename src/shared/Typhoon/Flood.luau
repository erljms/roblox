--!strict
-- How high the flood stands at any moment of a typhoon, and the water in the iron cave.

local Config = require("../Config/Typhoon")
local Island = require("../Config/Island")
local Calendar = require("./Calendar")

export type Level = {
	y: number,
	-- Studs per second. Negative while the water goes down.
	speed: number,
}

local Flood = {}

local rule = Config.flood

-- Goes from one level to another, and says how fast.
local function between(from: number, to: number, passed: number, seconds: number): Level
	local speed = (to - from) / seconds
	return { y = from + speed * passed, speed = speed }
end

-- Nil when there is no flood.
function Flood.levelAt(typhoon: Calendar.Typhoon, seconds: number): Level?
	local sinceStart, sinceEnd = seconds - typhoon.startsAt, seconds - typhoon.endsAt
	if sinceStart < 0 or sinceEnd >= rule.goneSeconds then
		return nil
	end
	local sea, ground = Island.seaLevel, rule.groundY
	local highest = ground + rule.depths[typhoon.rain][typhoon.signal]
	local beach = rule.beachSeconds
	if sinceStart < beach then
		return between(sea, ground, sinceStart, beach)
	elseif sinceEnd < 0 then
		local rising = typhoon.endsAt - typhoon.startsAt - beach
		return between(ground, highest, sinceStart - beach, rising)
	end
	local falling = rule.goneSeconds - beach
	if sinceEnd < falling then
		return between(highest, ground, sinceEnd, falling)
	end
	return between(ground, sea, sinceEnd - falling, beach)
end

-- The cave fills up to its ceiling in every typhoon, because it has no wind and no rain.
function Flood.caveLevelAt(typhoon: Calendar.Typhoon, seconds: number): Level?
	local sinceStart, sinceEnd = seconds - typhoon.startsAt, seconds - typhoon.endsAt
	if sinceStart < 0 or sinceEnd >= rule.goneSeconds then
		return nil
	end
	local cave = Config.cave
	if sinceEnd >= 0 then
		return between(cave.topY, cave.bottomY, sinceEnd, rule.goneSeconds)
	elseif sinceStart < cave.fillSeconds then
		return between(cave.bottomY, cave.topY, sinceStart, cave.fillSeconds)
	end
	return { y = cave.topY, speed = 0 }
end

-- How far a height is under the water. 0 above it.
function Flood.depth(level: Level?, y: number): number
	return if level then math.max(level.y - y, 0) else 0
end

return Flood
