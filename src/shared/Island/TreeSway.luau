--!strict
-- How far trees lean in strong wind.

local Config = require("../Config/Scenery")

local TreeSway = {}

local rule = Config.treeSway

-- 0 on any calm day, 1 in the strongest wind. `speed` is in studs per second.
function TreeSway.force(speed: number): number
	return math.clamp((speed - rule.startWind) / (rule.fullWind - rule.startWind), 0, 1)
end

-- How far a tree leans the way the wind blows, in radians. It swings there and halfway back. `beat` is a clock
-- that runs faster in strong wind.
function TreeSway.lean(force: number, beat: number, x: number, z: number): number
	-- Trees next to each other are a little apart, so the wind seems to roll through the forest.
	local own = (x + z) * 0.05 + math.sin(x * 12.9 + z * 78.2) * 1.2
	local wave = math.sin(beat + own) + 0.35 * math.sin(2.3 * beat + 1.7 * own)
	return math.rad(rule.angle) * force * (0.55 + 0.33 * wave)
end

-- How far its leaves go beyond that.
function TreeSway.rustle(force: number, beat: number, x: number, z: number): number
	return math.rad(rule.leafAngle) * force * math.sin(3.1 * beat + x * 0.7 + z * 1.3)
end

return TreeSway
