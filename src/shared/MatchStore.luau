--!strict
-- Connects MatchRecords to Roblox's MemoryStore, which both places can reach. Server only.

local MemoryStoreService = game:GetService("MemoryStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Joining = require(ReplicatedStorage.Shared.Config.Joining)
local MatchRecords = require(ReplicatedStorage.Shared.MatchRecords)

-- Looks the store up on every call, because even that errors in a place that isn't published. Inside
-- a call, MatchRecords catches it.
local function open(name: string): MatchRecords.Map
	return {
		GetAsync = function(_self, key)
			return MemoryStoreService:GetHashMap(name):GetAsync(key)
		end,
		SetAsync = function(_self, key, value, expiry)
			return MemoryStoreService:GetHashMap(name):SetAsync(key, value, expiry)
		end,
		UpdateAsync = function(_self, key, change, expiry)
			return MemoryStoreService:GetHashMap(name):UpdateAsync(key, change, expiry)
		end,
		RemoveAsync = function(_self, key)
			MemoryStoreService:GetHashMap(name):RemoveAsync(key)
		end,
	}
end

return MatchRecords.new(open("Matches"), open("PlayerMatches"), {
	expiry = Joining.recordTime,
	tries = Joining.storeTries,
	pause = function()
		task.wait(Joining.storeRetryTime)
	end,
})
