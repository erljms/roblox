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

-- How much health a burning piece loses in this time.
function Fire.damage(maxHealth: number, seconds: number): number
	return maxHealth * rule.burnShare * seconds
end

return Fire
