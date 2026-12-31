--!strict
-- When dry houses catch fire, and how fire burns and spreads.

local Config = require("../Config/Typhoon")

local Fire = {}

local rule = Config.fire

-- The chance that a house catches fire in the first, second and so on roll of a drought. The roll is for the
-- whole house, so a big one isn't sure to burn.
function Fire.chance(roll: number): number
	return rule.firstChance + rule.addedChance * (roll - 1)
end

function Fire.canBurn(material: string, isWet: boolean): boolean
	local found = Config.materials[material]
	return found ~= nil and found.burns and not isWet
end

-- From 0 to 1, for a fire of this many seconds.
function Fire.strength(age: number): number
	return math.clamp(age / rule.growSeconds, 0, 1)
end

function Fire.spreads(age: number): boolean
	return Fire.strength(age) >= rule.spreadStrength
end

-- How much health a burning piece loses in the last `seconds` of a fire of this age.
function Fire.damage(maxHealth: number, age: number, seconds: number): number
	local least, most = rule.burnShare[1], rule.burnShare[2]
	-- The strength halfway, so that slow and fast updates burn the same.
	local strength = Fire.strength(age - seconds / 2)
	return maxHealth * (least + (most - least) * strength) * seconds
end

-- True when a balde of water that a player throws reaches a piece. x, y and z go from the player to the middle of the
-- piece, and `lookX` and `lookZ` are where the player faces. `spare` makes the circle smaller.
function Fire.isInSplash(
	x: number,
	y: number,
	z: number,
	lookX: number,
	lookZ: number,
	spare: number
): boolean
	local fromX, fromZ = x - lookX * rule.splashDistance, z - lookZ * rule.splashDistance
	return math.sqrt(fromX * fromX + y * y + fromZ * fromZ) <= rule.splashRadius - spare
end

return Fire
