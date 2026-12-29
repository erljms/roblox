--!strict
-- How loud every sound of the surroundings is at one place and moment, from 0 to 1. Plain math, so it can be tested.

local Config = require("../Config/Sounds")
local Sky = require("../Survival/Sky")

export type Here = {
	-- Studs from the shore. Negative in the sea.
	inland: number,
	-- Height of the camera.
	y: number,
	-- From 0 to 24.
	hour: number,
	-- 0 on a clear day, 1 in the worst storm.
	storm: number,
	-- 0 when dry, 1 for the hardest rain.
	rain: number,
	isOutside: boolean,
	isInCave: boolean,
}

export type Levels = {
	Waves: number,
	Birds: number,
	Night: number,
	Breeze: number,
	Rain: number,
	RainOnRoof: number,
	Cave: number,
}

local SoundLevels = {}

local rule = Config.surroundings

local function between(value: number, from: number, to: number): number
	return math.clamp((value - from) / (to - from), 0, 1)
end

function SoundLevels.at(here: Here): Levels
	if here.isInCave then
		return {
			Waves = 0,
			Birds = 0,
			Night = 0,
			Breeze = 0,
			Rain = here.rain * rule.caveRain,
			RainOnRoof = 0,
			Cave = 1,
		}
	end
	local open = if here.isOutside then 1 else rule.indoors
	local day = Sky.daylight(here.hour)
	-- Animals hide when bad weather comes, so the silence is a warning too.
	local calm = 1 - between(here.storm, 0, rule.quietFromStorm)
	-- Out at sea there are no trees with birds and insects.
	local land = between(here.inland, 0, rule.landFade)
	return {
		Waves = open
			* (1 - between(here.inland, rule.wavesFull, rule.wavesEnd))
			* (rule.calmWaves + (1 - rule.calmWaves) * here.storm),
		Birds = open * calm * land * day,
		Night = open * calm * land * (1 - day),
		Breeze = open * calm * between(here.y, rule.breezeFrom, rule.breezeFull),
		Rain = if here.isOutside then here.rain else here.rain * rule.indoorRain,
		RainOnRoof = if here.isOutside then 0 else here.rain,
		Cave = 0,
	}
end

-- One step from `level` toward `goal`, so nothing starts or stops with a jump.
function SoundLevels.ease(level: number, goal: number, seconds: number): number
	local step = seconds / rule.changeSeconds
	return level + math.clamp(goal - level, -step, step)
end

-- Seconds between a flash and its thunder. Longer than the short real delay, so that it feels far away.
function SoundLevels.thunderDelay(distance: number): number
	return distance / Config.thunderSpeed
end

return SoundLevels
