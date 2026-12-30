--!strict
-- The money each player has in this match, the merchant's store, and the radio. This file has the functions other
-- systems use; the work is in the modules inside.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)

local Accounts = require(script.Accounts)
local Flashlight = require(script.Flashlight)
local Radio = require(script.Radio)
local Requests = require(script.Requests)
local Savings = require(script.Savings)

local Money: Contracts.Money = {
	start = function()
		Accounts.start()
		Radio.start()
		Flashlight.start()
		Requests.start()
		Savings.start()
	end,

	getBalance = Accounts.balance,
	spend = Accounts.spend,
}

return Money
