--!strict
-- How strong pieces are. Health is kept as a share from 0 to 1, so a piece that gets wet and dries again
-- ends up as it was.

local Config = require("../Config/Building")

local Health = {}

function Health.max(material: string, isWet: boolean): number
	local rule = Config.materials[material]
	return if isWet and rule.weakWhenWet then rule.health * Config.wetHealth else rule.health
end

-- Returns the new share.
function Health.damage(share: number, amount: number, material: string, isWet: boolean): number
	-- Written this way around so that NaN also stops here.
	if not (amount > 0) then
		return share
	end
	return math.max(share - amount / Health.max(material, isWet), 0)
end

-- Returns the share after one hit with the martilyo.
function Health.repair(share: number): number
	return math.min(share + Config.repairShare, 1)
end

return Health
