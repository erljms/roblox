--!strict
-- What building, upgrading and repairing cost, and what taking down gives back.

local Config = require("../Config/Building")

-- Item id -> amount.
export type Cost = { [string]: number }

local Costs = {}

local function withBonus(cost: Cost, bonus: number): Cost
	local result: Cost = {}
	for item, amount in cost do
		result[item] = math.max(math.round(amount * bonus), 1)
	end
	return result
end

function Costs.toBuild(kind: string, bonus: number): Cost
	return withBonus(Config.pieces[kind].cost, bonus)
end

-- Nil when the piece is already as strong as it gets.
function Costs.toUpgrade(material: string, bonus: number): Cost?
	local upgrade = Config.materials[material].upgrade
	return if upgrade then withBonus(upgrade.cost, bonus) else nil
end

function Costs.toRepair(material: string): Cost
	return table.clone(Config.materials[material].repair)
end

-- Counts everything that went into the piece, also its upgrades. `share` is its health from 0 to 1.
function Costs.refund(kind: string, material: string, share: number): Cost
	local piece = Config.pieces[kind]
	local spent: Cost = table.clone(piece.cost)
	local step = piece.material
	while step ~= material do
		local upgrade = Config.materials[step].upgrade
		if upgrade == nil then
			break
		end
		for item, amount in upgrade.cost do
			spent[item] = (spent[item] or 0) + amount
		end
		step = upgrade.next
	end

	local refund: Cost = {}
	for item, amount in spent do
		local back = math.floor(amount * Config.refundShare * share)
		if back > 0 then
			refund[item] = back
		end
	end
	return refund
end

-- For players, like "2 Kahoy, 10 Kogon".
function Costs.describe(cost: Cost): string
	local names: { string } = {}
	for item in cost do
		table.insert(names, item)
	end
	table.sort(names)
	local parts: { string } = {}
	for _, item in names do
		table.insert(parts, `{cost[item]} {item}`)
	end
	return table.concat(parts, ", ")
end

return Costs
