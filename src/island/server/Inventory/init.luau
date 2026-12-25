--!strict
-- What each player carries.
-- Stand-in: Phase 3 replaces the insides. The functions must keep matching Contracts.Inventory.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)
local Signal = require(ReplicatedStorage.Shared.Signal)

local itemUsed = Signal.new() :: Signal.Signal<{ userId: number, itemId: string }>

-- User id -> item id -> amount. Kept by user id so it survives a rejoin.
local carried: { [number]: { [string]: number } } = {}

local function count(userId: number, itemId: string): number
	local items = carried[userId]
	return if items then items[itemId] or 0 else 0
end

local function set(userId: number, itemId: string, amount: number)
	local items = carried[userId] or {}
	items[itemId] = amount
	carried[userId] = items
end

local Inventory: Contracts.Inventory = {
	start = function() end,

	give = function(userId, itemId, amount)
		set(userId, itemId, count(userId, itemId) + amount)
		return amount
	end,

	take = function(userId, itemId, amount)
		local owned = count(userId, itemId)
		if owned < amount then
			return false
		end
		set(userId, itemId, owned - amount)
		return true
	end,

	count = count,

	-- The stand-in can't tell tools from resources, so it clears everything.
	clearCarried = function(userId)
		carried[userId] = nil
	end,

	getFires = function()
		return {}
	end,

	itemUsed = itemUsed,
}

return Inventory
