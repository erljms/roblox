--!strict
-- Turns a player's height over time into fall damage. Plain math, so the tests can check it.

local Config = require("../Config/Survival")

export type Fall = {
	lastY: number,
	-- Where they last stood, walked or climbed.
	topY: number,
	-- Since then.
	seconds: number,
	isFalling: boolean,
	-- How often in a row they seemed to stand still, and how low.
	slowLooks: number,
	landedY: number,
}

local Falls = {}

function Falls.new(y: number): Fall
	return {
		lastY = y,
		topY = y,
		seconds = 0,
		isFalling = false,
		slowLooks = 0,
		landedY = y,
	}
end

-- After the game moved the player, which looks like a fall.
function Falls.reset(fall: Fall, y: number)
	fall.lastY = y
	fall.topY = y
	fall.seconds = 0
	fall.isFalling = false
	fall.slowLooks = 0
end

-- `y` is the height now, `seconds` after the last step. Returns the health to take, which is mostly 0.
function Falls.step(fall: Fall, y: number, seconds: number, isInWater: boolean): number
	local rule = Config.falls
	if isInWater or seconds <= 0 then
		Falls.reset(fall, y)
		return 0
	end
	local speed = (fall.lastY - y) / seconds
	fall.lastY = y
	fall.seconds += seconds
	if speed > rule.gravity * fall.seconds * rule.movedTimes + rule.movedExtra then
		Falls.reset(fall, y)
		return 0
	end
	if speed > rule.falling then
		fall.isFalling = true
	end

	local slow = if fall.isFalling then rule.landed else rule.walking
	if speed > slow then
		fall.slowLooks = 0
		return 0
	end
	fall.landedY = if fall.slowLooks == 0 then y else math.min(fall.landedY, y)
	fall.slowLooks += 1
	if fall.slowLooks < rule.slowLooks then
		return 0
	elseif not fall.isFalling then
		fall.topY = y
		fall.seconds = 0
		return 0
	end
	local height = fall.topY - fall.landedY
	Falls.reset(fall, y)
	return math.max(height - rule.free, 0) * rule.perStud
end

return Falls
