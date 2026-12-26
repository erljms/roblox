--!strict
-- The money each player has in this match, the merchant's store, and the radio. This file has the functions other
-- systems use; the work is in the modules inside. Saved money and the win bonus come later in Phase 7.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)

local Accounts = require(script.Accounts)
local Radio = require(script.Radio)
local Requests = require(script.Requests)

local Money: Contracts.Money = {
	start = function()
		Accounts.start()
		Radio.start()
		Requests.start()
	end,

	getBalance = Accounts.balance,
	spend = Accounts.spend,
}

return Money
