--!strict
-- How much faster a class swims and walks uphill.

export type Bonuses = { swim: number, climb: number }
export type Situation = {
	isSwimming: boolean,
	-- How much the ground goes up for one stud forward. Negative is downhill.
	rise: number,
}

local Speed = {}

-- Ground that is less steep than this counts as flat.
local UPHILL = math.tan(math.rad(10))
local TINY = 0.01

-- A multiplier for the walking speed.
function Speed.factor(situation: Situation, bonuses: Bonuses): number
	if situation.isSwimming then
		return bonuses.swim
	end
	return if situation.rise > UPHILL then bonuses.climb else 1
end

-- `normalX/Y/Z` is the direction that points straight out of the ground, and `walkX/Z` the way someone walks.
function Speed.rise(
	normalX: number,
	normalY: number,
	normalZ: number,
	walkX: number,
	walkZ: number
): number
	local walking = math.sqrt(walkX * walkX + walkZ * walkZ)
	if walking < TINY or normalY < TINY then
		return 0
	end
	return -(normalX * walkX + normalZ * walkZ) / walking / normalY
end

return Speed
