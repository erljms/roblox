--!strict
-- Connects Saves to Roblox's data store, which both places can reach. Server only.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local Money = require(ReplicatedStorage.Shared.Config.Money)
local Saves = require(ReplicatedStorage.Shared.Save.Saves)

-- Test buttons give free money, and Studio reaches the same stores as the real game. Neither may touch what
-- players earned.
local IS_TEST = Debug.enabled or RunService:IsStudio()
local NAME = if IS_TEST then "PlayersTest" else "Players"

-- Studio can only save in a published place that allows it. Without that, it remembers until you press Stop.
local memory: { [string]: any } = {}
local usesMemory = false

local function call(action: () -> any, instead: () -> any): any
	if usesMemory then
		return instead()
	elseif not RunService:IsStudio() then
		return action()
	end
	local ok, result = pcall(action)
	if ok then
		return result
	end
	usesMemory = true
	warn(`Studio can't save here, so money and classes last until you stop: {result}`)
	return instead()
end

-- Looks the store up on every call, because even that can fail. Saves catches it.
local store: Saves.Store = {
	GetAsync = function(_self, key)
		return call(function()
			return (DataStoreService:GetDataStore(NAME):GetAsync(key))
		end, function()
			return memory[key]
		end)
	end,

	UpdateAsync = function(_self, key, change)
		return call(function()
			return (DataStoreService:GetDataStore(NAME):UpdateAsync(key, change))
		end, function()
			local value = change(memory[key])
			if value ~= nil then
				memory[key] = value
			end
			return value
		end)
	end,
}

return Saves.new(store, {
	tries = Money.saving.tries,
	pause = function()
		task.wait(Money.saving.retrySeconds)
	end,
})
