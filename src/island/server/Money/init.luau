--!strict
-- The money each player has in this match.
-- Stand-in: Phase 7 replaces the insides. The functions must keep matching Contracts.Money.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)

-- User id -> money. Kept by user id so it survives a rejoin.
local balances: { [number]: number } = {}

local function getBalance(userId: number): number
	return balances[userId] or 0
end

local Money: Contracts.Money = {
	start = function() end,

	getBalance = getBalance,

	spend = function(userId, amount)
		local balance = getBalance(userId)
		if balance < amount then
			return false
		end
		balances[userId] = balance - amount
		return true
	end,
}

return Money
