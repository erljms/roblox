--!strict
-- The money each player has in this match, the merchant's store, and the radio. This file has the functions other
-- systems use; the work is in the modules inside.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)

local Accounts = require(script.Accounts)
local Achievements = require(script.Achievements)
local FishTrade = require(script.FishTrade)
local Flashlight = require(script.Flashlight)
local Radio = require(script.Radio)
local Requests = require(script.Requests)
local Rewards = require(script.Rewards)
local Savings = require(script.Savings)

local Money: Contracts.Money = {
	start = function()
		Accounts.start()
		Radio.start()
		Flashlight.start()
		Rewards.start()
		FishTrade.start()
		-- Opens the store, so what listens to that is ready.
		Requests.start()
		Achievements.start()
		Savings.start()
	end,

	getBalance = Accounts.balance,
	spend = Accounts.spend,
}

return Money
