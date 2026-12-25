--!strict
-- The time of day, from how long the match has been going. Plain math, so the server and every client get the
-- same answer without sending anything.

local Config = require("../Config/Survival")

local Sky = {}

local HOURS = 24

-- From 0 to 24, like Lighting.ClockTime.
function Sky.hourAt(seconds: number): number
	local now = seconds % (Config.daySeconds + Config.nightSeconds)
	local dayHours = Config.sunset - Config.sunrise
	if now < Config.daySeconds then
		return Config.sunrise + dayHours * now / Config.daySeconds
	end
	local share = (now - Config.daySeconds) / Config.nightSeconds
	return (Config.sunset + (HOURS - dayHours) * share) % HOURS
end

function Sky.isNight(seconds: number): boolean
	local hour = Sky.hourAt(seconds)
	return hour < Config.sunrise or hour >= Config.sunset
end

-- 1 in the day, 0 at night, and in between around sunrise and sunset.
function Sky.daylight(hour: number): number
	local twilight = Config.twilight
	local sinceSunrise = (hour - Config.sunrise + twilight) / (2 * twilight)
	local untilSunset = (Config.sunset + twilight - hour) / (2 * twilight)
	return math.clamp(math.min(sinceSunrise, untilSunset), 0, 1)
end

return Sky
