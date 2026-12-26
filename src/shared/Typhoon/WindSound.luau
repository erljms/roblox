--!strict
-- How loud the wind is, so that it swells before a storm until the siren.

local Config = require("../Config/Beach")

local WindSound = {}

local rule = Config.wind

-- `signal` is 0 until a typhoon starts.
function WindSound.target(state: string, signal: number): number
	if state == "Typhoon" then
		return rule.typhoon[math.clamp(signal, 1, #rule.typhoon)]
	end
	return rule.loudness[state] or 0
end

function WindSound.next(loudness: number, state: string, signal: number, seconds: number): number
	local target = WindSound.target(state, signal)
	if loudness > target then
		return math.max(loudness - rule.fall * seconds, target)
	end
	local speed = if state == "Typhoon" then rule.rise else rule.swell
	return math.min(loudness + speed * seconds, target)
end

-- Gusts at one moment: a share of the loudness that comes and goes.
function WindSound.gust(now: number): number
	return 0.85 + 0.1 * math.sin(now * 0.7) + 0.05 * math.sin(now * 1.9)
end

function WindSound.pitch(loudness: number): number
	return rule.pitch[1] + (rule.pitch[2] - rule.pitch[1]) * loudness
end

return WindSound
