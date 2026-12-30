--!strict
-- What each player already sold to the merchant, by user id, so nobody gets around the limits by leaving and rejoining.

local Config = require("../Config/Money")
local Selling = require("./Selling")

export type Sales = {
	-- How much money the merchant still pays them for fish.
	left: (self: Sales, userId: number) -> number,
	hasSoldGolden: (self: Sales, userId: number) -> boolean,
	-- How many of `has` they can sell now.
	most: (self: Sales, userId: number, kind: Selling.Kind, has: number) -> number,
	-- Returns what it pays. 0, and nothing is counted, when it is more than they can sell.
	sell: (self: Sales, userId: number, kind: Selling.Kind, amount: number) -> number,
	hasFilled: (self: Sales, userId: number) -> boolean,
	-- What the merchant asks for. False when they already brought it on this visit.
	fill: (self: Sales, userId: number) -> boolean,
	nextTyphoon: (self: Sales) -> (),
	nextVisit: (self: Sales) -> (),
}

local Sales = {}

function Sales.new(): Sales
	local sold: { [number]: number } = {}
	local golden: { [number]: boolean } = {}
	local filled: { [number]: boolean } = {}

	return {
		left = function(_self, userId)
			return Config.fish.limit - (sold[userId] or 0)
		end,

		hasSoldGolden = function(_self, userId)
			return golden[userId] == true
		end,

		most = function(self, userId, kind, has)
			return Selling.most(kind, has, self:left(userId), self:hasSoldGolden(userId))
		end,

		sell = function(self, userId, kind, amount)
			-- Written this way around so that a number that isn't one also stops here.
			if not (amount >= 1 and amount % 1 == 0) then
				return 0
			elseif self:most(userId, kind, amount) < amount then
				return 0
			end
			local pay = amount * kind.price
			if Selling.isGolden(kind) then
				golden[userId] = true
			else
				sold[userId] = (sold[userId] or 0) + pay
			end
			return pay
		end,

		hasFilled = function(_self, userId)
			return filled[userId] == true
		end,

		fill = function(_self, userId)
			if filled[userId] then
				return false
			end
			filled[userId] = true
			return true
		end,

		nextTyphoon = function(_self)
			table.clear(sold)
		end,

		nextVisit = function(_self)
			table.clear(filled)
		end,
	}
end

return Sales
