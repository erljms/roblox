--!strict
-- The sea pulls back before a typhoon and comes back after the siren. How far it has sunk at any moment, and
-- where. Always over before the typhoon starts, so the flood begins from the normal sea.

local Beach = require("../Config/Beach")
local Config = require("../Config/Typhoon")
local Flood = require("./Flood")
local Island = require("../Config/Island")
local Shape = require("../Island/Shape")

local Tide = {}

local rule = Beach.sea

-- How far the sea has sunk this long before a typhoon, and how fast that grows. Nil on every other moment.
function Tide.dropAt(secondsBefore: number): Flood.Level?
	local out = Config.signsBefore - secondsBefore
	local back = Config.sirenBefore - rule.graceSeconds - secondsBefore
	if out < 0 or back >= rule.backSeconds then
		return nil
	elseif out < rule.outSeconds then
		local speed = rule.drop / rule.outSeconds
		return { y = speed * out, speed = speed }
	elseif back < 0 then
		return { y = rule.drop, speed = 0 }
	end
	local speed = rule.drop / rule.backSeconds
	return { y = rule.drop - speed * back, speed = -speed }
end

-- How much of the drop there is at a point: 1 along the beach, and 0 inland and far out at sea.
function Tide.share(x: number, z: number): number
	local inland = Shape.distanceInland(x, z)
	if inland >= 0 then
		return math.max(1 - inland / rule.riverStretch, 0)
	end
	return math.clamp((inland + rule.zeroAt) / (rule.zeroAt - rule.fullUntil), 0, 1)
end

-- The height of the sea at a point.
function Tide.seaY(drop: number, x: number, z: number): number
	return if drop <= 0 then Island.seaLevel else Island.seaLevel - drop * Tide.share(x, z)
end

return Tide
