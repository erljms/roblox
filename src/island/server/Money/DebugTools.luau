--!strict
-- Test buttons for money, only while Debug.enabled is on.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Money)
local Payouts = require(ReplicatedStorage.Shared.Money.Payouts)

local Accounts = require(script.Parent.Accounts)
local Inventory = require(script.Parent.Parent.Inventory)

local DebugTools = {}

-- Must be the same before and after fake requests.
local function printSnapshot(userId: number)
	local parts = { `money {Accounts.balance(userId)}` }
	for _, good in Config.goods do
		table.insert(parts, `{good.item} {Inventory.count(userId, good.item)}`)
	end
	print(`Money snapshot: {table.concat(parts, ", ")}`)
end

function DebugTools.run(player: Player, tool: any): string?
	if tool == "Money" then
		Accounts.add(player.UserId, Config.testMoney)
		return `You got {Payouts.peso(Config.testMoney)}`
	elseif tool == "Snapshot" then
		printSnapshot(player.UserId)
	end
	return nil
end

return DebugTools
