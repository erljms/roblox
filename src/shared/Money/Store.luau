--!strict
-- Whether someone may buy something at the merchant's store, and the trade itself.

local Config = require("../Config/Money")
local Payouts = require("./Payouts")

-- Someone at the store.
export type Visitor = {
	-- False when they are knocked down or out.
	canAct: boolean,
	-- The merchant is there and sells.
	isOpen: boolean,
	isNear: boolean,
}
export type Buyer = Visitor & {
	-- They have this already, and one is the most.
	hasOne: boolean,
	balance: number,
	-- The share they pay less, from 0 to 1.
	discount: number,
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

-- In whole pesos. `discount` is the share that goes off.
function Store.price(good: Config.Good, discount: number): number
	return math.round(good.price * (1 - discount))
end

-- Why they can't buy or sell anything here, or nil.
function Store.visitProblem(visitor: Visitor): string?
	if not visitor.canAct then
		return "You can't do that now"
	elseif not visitor.isOpen then
		return "The merchant is away"
	elseif not visitor.isNear then
		return "You're too far from the store"
	end
	return nil
end

-- Why they can't buy it, or nil. Only the bag's room isn't known yet: see trade.
function Store.problem(good: Config.Good, buyer: Buyer): string?
	local problem = Store.visitProblem(buyer)
	local price = Store.price(good, buyer.discount)
	if problem then
		return problem
	elseif buyer.hasOne then
		return "You already have one"
	elseif buyer.balance < price then
		return `You need {Payouts.peso(price - buyer.balance)} more`
	end
	return nil
end

-- All of it or nothing. The goods go first, because only the bag knows how many fit.
function Store.trade(good: Config.Good, price: number, trader: Trader): string?
	local fits = trader.give(good.item, good.amount)
	local problem: string? = nil
	if fits < good.amount then
		problem = "Your bag has no room for this"
	elseif not trader.spend(price) then
		problem = "You don't have enough money"
	end
	if problem and fits > 0 then
		trader.take(good.item, fits)
	end
	return problem
end

return Store
