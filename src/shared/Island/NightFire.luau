--!strict
-- Decides when a campfire burns.

local Config = require("../Config/Island")

local NightFire = {}

-- Fires with this CollectionService tag follow the time of day.
NightFire.TAG = "NightFire"

-- `clockTime` is the hour, from 0 to 24, like Lighting.ClockTime.
function NightFire.isNight(clockTime: number): boolean
	local rule = Config.nightFire
	return clockTime >= rule.lightsAt or clockTime < rule.goesOutAt
end

function NightFire.isLit(clockTime: number): boolean
	return not Config.nightFire.onlyAtNight or NightFire.isNight(clockTime)
end

return NightFire
