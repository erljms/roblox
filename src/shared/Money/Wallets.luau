--!strict
-- The money of everyone in a match, by user id. Every change goes through here, so nobody is paid twice or can
-- spend what they don't have.

local Contracts = require("../Contracts")
local Payouts = require("./Payouts")

export type Wallets = {
	balance: (self: Wallets, userId: number) -> number,
	add: (self: Wallets, userId: number, amount: number) -> (),
	-- Returns false, and takes nothing, if they can't afford it.
	spend: (self: Wallets, userId: number, amount: number) -> boolean,
	-- Returns how much they got: 0 if this typhoon already paid them.
	payTyphoon: (self: Wallets, userId: number, typhoon: Contracts.TyphoonInfo) -> number,
}

local Wallets = {}

local function isAmount(amount: number): boolean
	-- Also false for a number that isn't one, because every comparison with it is.
	return amount >= 0 and amount < math.huge and amount % 1 == 0
end

function Wallets.new(): Wallets
	local balances: { [number]: number } = {}
	-- User id -> the numbers of the typhoons that paid them.
	local paid: { [number]: { [number]: boolean } } = {}

	return {
		balance = function(_self, userId)
			return balances[userId] or 0
		end,

		add = function(_self, userId, amount)
			assert(isAmount(amount), `{amount} is not an amount of money`)
			balances[userId] = (balances[userId] or 0) + amount
		end,

		spend = function(_self, userId, amount)
			local balance = balances[userId] or 0
			if not isAmount(amount) or balance < amount then
				return false
			end
			balances[userId] = balance - amount
			return true
		end,

		payTyphoon = function(self, userId, typhoon)
			local already = paid[userId] or {}
			paid[userId] = already
			if already[typhoon.number] then
				return 0
			end
			already[typhoon.number] = true
			local amount = Payouts.amount(typhoon.signal, typhoon.rain)
			self:add(userId, amount)
			return amount
		end,
	}
end

return Wallets
