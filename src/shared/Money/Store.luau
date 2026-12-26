--!strict
-- Whether someone may buy something at the merchant's store, and the trade itself.

local Config = require("../Config/Money")
local Payouts = require("./Payouts")

export type Buyer = {
	-- False when they are knocked down or out.
	canAct: boolean,
	-- The merchant is there and sells.
	isOpen: boolean,
	isNear: boolean,
	-- They have this already, and one is the most.
	hasOne: boolean,
	balance: number,
}
-- What a trade does to the bag and the money of one player. `give` returns how many fit.
export type Trader = {
	give: (item: string, amount: number) -> number,
	take: (item: string, amount: number) -> boolean,
	spend: (amount: number) -> boolean,
}

local Store = {}

-- `id` comes from a client, so it can be anything.
function Store.find(id: any): Config.Good?
	for _, good in Config.goods do
		if good.id == id then
			return good
		end
	end
	return nil
end

-- Why they can't buy it, or nil. Only the bag's room isn't known yet: see trade.
function Store.problem(good: Config.Good, buyer: Buyer): string?
	if not buyer.canAct then
		return "You can't buy anything now"
	elseif not buyer.isOpen then
		return "The merchant is away"
	elseif not buyer.isNear then
		return "You're too far from the store"
	elseif buyer.hasOne then
		return "You already have one"
	elseif buyer.balance < good.price then
		return `You need {Payouts.peso(good.price - buyer.balance)} more`
	end
	return nil
end

-- All of it or nothing. The goods go first, because only the bag knows how many fit.
function Store.trade(good: Config.Good, trader: Trader): string?
	local fits = trader.give(good.item, good.amount)
	local problem: string? = nil
	if fits < good.amount then
		problem = "Your bag has no room for this"
	elseif not trader.spend(good.price) then
		problem = "You don't have enough money"
	end
	if problem and fits > 0 then
		trader.take(good.item, fits)
	end
	return problem
end

return Store
