--!strict
-- Turns a player's height over time into fall damage. Plain math, so the tests can check it.

local Config = require("../Config/Survival")

export type Fall = {
	lastY: number,
	-- Where they last stood, walked or climbed.
	topY: number,
	isFalling: boolean,
}

local Falls = {}

function Falls.new(y: number): Fall
	return { lastY = y, topY = y, isFalling = false }
end

-- After the game moved the player, which looks like a fall.
function Falls.reset(fall: Fall, y: number)
	fall.lastY = y
	fall.topY = y
	fall.isFalling = false
end

-- `y` is the height now, `seconds` after the last step. Returns the health to take, which is mostly 0.
function Falls.step(fall: Fall, y: number, seconds: number, isInWater: boolean): number
	local rule = Config.falls
	if isInWater or seconds <= 0 then
		Falls.reset(fall, y)
		return 0
	end
	local speed = (fall.lastY - y) / seconds
	if speed > rule.moved then
		Falls.reset(fall, y)
		return 0
	end
	fall.lastY = y
	if speed > rule.falling then
		fall.isFalling = true
	end

	if not fall.isFalling then
		if speed <= rule.walking then
			fall.topY = y
		end
		return 0
	elseif speed >= rule.landed then
		return 0
	end
	local height = fall.topY - y
	Falls.reset(fall, y)
	return math.max(height - rule.free, 0) * rule.perStud
end

return Falls
