--!strict
-- Test buttons for money and classes, only while Debug.enabled is on.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Money)
local Payouts = require(ReplicatedStorage.Shared.Money.Payouts)
local Selling = require(ReplicatedStorage.Shared.Money.Selling)

local Accounts = require(script.Parent.Accounts)
local Achievements = require(script.Parent.Achievements)
local Chosen = require(script.Parent.Parent.Classes.Chosen)
local FishTrade = require(script.Parent.FishTrade)
local Inventory = require(script.Parent.Parent.Inventory)
local Rewards = require(script.Parent.Rewards)

local DebugTools = {}

local FREE_FISH = 5
-- Nobody has this user id, so each press is someone else.
local nextRescued = 0

-- Must be the same before and after fake requests.
local function printSnapshot(userId: number)
	local parts = { `money {Accounts.balance(userId)}` }
	for _, good in Config.goods do
		table.insert(parts, `{good.item} {Inventory.count(userId, good.item)}`)
	end
	for _, kind in Selling.kinds do
		table.insert(parts, `{kind.item} {Inventory.count(userId, kind.item)}`)
	end
	print(`Money snapshot: {table.concat(parts, ", ")}`)
end

function DebugTools.run(player: Player, tool: any): string?
	if tool == "Money" then
		Accounts.add(player.UserId, Config.testMoney)
		return `You got {Payouts.peso(Config.testMoney)}`
	elseif tool == "Class" then
		return `You are now a {Chosen.testNext(player.UserId)}`
	elseif tool == "Snapshot" then
		printSnapshot(player.UserId)
	elseif tool == "Fish" then
		for _, kind in Selling.kinds do
			Inventory.give(player.UserId, kind.item, FREE_FISH)
		end
	elseif tool == "Request" then
		FishTrade.nextVisit()
		return "The merchant asks for something else"
	elseif tool == "Repair" then
		Rewards.repaired(player.UserId)
	elseif tool == "Rescue" then
		nextRescued -= 1
		Rewards.rescued(player.UserId, nextRescued * 1e6)
	elseif tool == "Dog" then
		Rewards.dogFound(player.UserId)
	elseif tool == "Achievement" then
		Achievements.earn(player.UserId, Config.achievements[1])
	end
	return nil
end

return DebugTools
