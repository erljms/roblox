--!strict
-- Which things the merchant buys from players, and what he pays for them.

local Config = require("../Config/Money")
local Resources = require("../Config/Resources")

export type Kind = {
	-- An id from Config/Resources.
	item: string,
	label: string,
	-- A group from Config.fish.prices.
	tier: string,
	price: number,
}

local Selling = {}

-- In the order of the bag.
local kinds: { Kind } = {}
for _, item in Resources.itemOrder do
	local rule = Resources.items[item]
	-- `fish` comes with the kinds of fish. Until those are in, there is only the plain one.
	local tier: string? = (rule :: any).fish or Config.fish.plain[item]
	if tier then
		table.insert(
			kinds,
			{ item = item, label = rule.label, tier = tier, price = Config.fish.prices[tier] }
		)
	end
end
Selling.kinds = kinds

-- `id` comes from a client, so it can be anything.
function Selling.find(id: any): Kind?
	for _, kind in kinds do
		if kind.item == id then
			return kind
		end
	end
	return nil
end

function Selling.isGolden(kind: Kind): boolean
	return kind.tier == Config.fish.golden
end

-- How many of `has` the merchant takes, when this much of the limit is left.
function Selling.most(kind: Kind, has: number, left: number, hasSoldGolden: boolean): number
	if Selling.isGolden(kind) then
		return if hasSoldGolden then 0 else math.min(has, 1)
	end
	return math.min(has, left // kind.price)
end

return Selling
