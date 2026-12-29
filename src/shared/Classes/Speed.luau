--!strict
-- How much faster a class swims, and walks uphill or climbs a ladder.

export type Bonuses = { swim: number, climb: number }
export type Situation = {
	state: "Walking" | "Swimming" | "Climbing",
	-- How much the ground goes up for one stud forward. Negative is downhill.
	rise: number,
}

local Speed = {}

-- Ground that is less steep than this counts as flat.
local UPHILL = math.tan(math.rad(10))
local TINY = 0.01

-- A multiplier for the walking speed.
function Speed.factor(situation: Situation, bonuses: Bonuses): number
	if situation.state == "Swimming" then
		return bonuses.swim
	elseif situation.state == "Climbing" or situation.rise > UPHILL then
		return bonuses.climb
	end
	return 1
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
