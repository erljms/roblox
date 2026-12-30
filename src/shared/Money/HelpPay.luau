--!strict
-- What helping others pays, by user id, and how long the lost dog's discount lasts.

local Config = require("../Config/Money")

export type HelpPay = {
	-- Both return what it pays, which is 0 once the limit is reached.
	repair: (self: HelpPay, userId: number) -> number,
	rescue: (self: HelpPay, userId: number, helped: number) -> number,
	nextTyphoon: (self: HelpPay) -> (),
}

local HelpPay = {}

local rule = Config.helping

function HelpPay.new(): HelpPay
	local got: { [number]: number } = {}
	-- Helper's user id -> whom they were paid for, in this match.
	local rescued: { [number]: { [number]: boolean } } = {}

	local function pay(userId: number, amount: number): number
		local before = got[userId] or 0
		local part = math.min(amount, rule.limit - before)
		got[userId] = before + part
		return part
	end

	return {
		repair = function(_self, userId)
			return pay(userId, rule.repair)
		end,

		rescue = function(_self, userId, helped)
			local already = rescued[userId] or {}
			rescued[userId] = already
			if userId == helped or already[helped] then
				return 0
			end
			local amount = pay(userId, rule.rescue)
			-- Without pay it may still pay another time.
			already[helped] = amount > 0
			return amount
		end,

		nextTyphoon = function(_self)
			table.clear(got)
		end,
	}
end

-- Both are days of the match with the part of the day, such as 12.5. `foundAt` is nil for who didn't find the dog.
function HelpPay.hasDiscount(foundAt: number?, now: number): boolean
	return foundAt ~= nil and now - foundAt < Config.dog.days
end

return HelpPay
