--!strict
-- What players carry, and everything they gather and make. The functions match Contracts.Inventory.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)

local Bags = require(script.Bags)
local Fires = require(script.Fires)
local HeldItem = require(script.HeldItem)
local RareFind = require(script.RareFind)
local Requests = require(script.Requests)
local Spots = require(script.Spots)
local Swings = require(script.Swings)
local UseItem = require(script.UseItem)

local Inventory: Contracts.Inventory = {
	start = function()
		Spots.start()
		Fires.start()
		HeldItem.start()
		Swings.start()
		Requests.start()
		RareFind.start()
	end,

	give = Bags.give,
	take = Bags.take,
	count = Bags.count,

	clearCarried = function(userId)
		Bags.clearCarried(userId)
		HeldItem.clear(userId)
	end,

	getFires = Fires.list,
	itemUsed = UseItem.itemUsed,
}

return Inventory
