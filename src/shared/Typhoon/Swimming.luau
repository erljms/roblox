--!strict
-- When water is deep enough that people can only swim, and how fast they may rise in it. Heights are in studs.

local Config = require("../Config/Typhoon")

local Swimming = {}

local rule = Config.swimming

-- `middle` is the middle of the body. `surface` is nil when there is no water surface near it, which for someone who
-- is swimming means they are far under. `ground` is nil when nothing solid is close below.
function Swimming.onlySwims(
	middle: number,
	surface: number?,
	ground: number?,
	isSwimming: boolean
): boolean
	if surface == nil then
		return isSwimming
	elseif middle - surface > rule.inWater then
		return false
	end
	return ground == nil or surface - ground >= rule.depth
end

-- Whether something with its top at `top` is a place to climb out.
function Swimming.isLedge(top: number, surface: number): boolean
	return top >= surface + rule.ledge[1] and top <= surface + rule.ledge[2]
end

-- The fastest someone may go up, so that they stop at the surface instead of flying out of it.
function Swimming.mostRise(middle: number, surface: number): number
	return math.max((surface - rule.restBelow - middle) * rule.slowing, -rule.sinkSpeed)
end

return Swimming
