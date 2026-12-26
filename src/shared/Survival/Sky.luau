--!strict
-- The time of day, from how much of the calendar's day is over. Plain math, so the server and every client get
-- the same answer.

local Config = require("../Config/Survival")

local Sky = {}

local HOURS = 24
-- As a share of a day.
local JUST_AFTER = 0.002

-- From 0 to 24, like Lighting.ClockTime. `share` is 0 at sunrise and 1 at the next one. Above 1 it goes on with
-- the next day.
function Sky.hourAt(share: number): number
	local now = share % 1
	local light = Config.lightShare
	local dayHours = Config.sunset - Config.sunrise
	if now < light then
		return Config.sunrise + dayHours * now / light
	end
	return (Config.sunset + (HOURS - dayHours) * (now - light) / (1 - light)) % HOURS
end

function Sky.isNight(share: number): boolean
	local hour = Sky.hourAt(share)
	return hour < Config.sunrise or hour >= Config.sunset
end

-- The share of a day until just after the next sunset or sunrise.
function Sky.untilChange(share: number): number
	local now = share % 1
	return (if now < Config.lightShare then Config.lightShare else 1) - now + JUST_AFTER
end

-- 1 in the day, 0 at night, and in between around sunrise and sunset.
function Sky.daylight(hour: number): number
	local twilight = Config.twilight
	local sinceSunrise = (hour - Config.sunrise + twilight) / (2 * twilight)
	local untilSunset = (Config.sunset + twilight - hour) / (2 * twilight)
	return math.clamp(math.min(sinceSunrise, untilSunset), 0, 1)
end

return Sky
