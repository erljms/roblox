--!strict
-- Who is in this match, their teams, and ending it.
-- Stand-in: Phase 1 replaces the insides. The functions must keep matching Contracts.Match.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)
local Signal = require(ReplicatedStorage.Shared.Signal)

local playerJoined = Signal.new() :: Signal.Signal<Player>
local playerAway = Signal.new() :: Signal.Signal<number>

local Match: Contracts.Match = {
	start = function()
		Players.PlayerAdded:Connect(function(player)
			playerJoined:fire(player)
		end)
		Players.PlayerRemoving:Connect(function(player)
			playerAway:fire(player.UserId)
		end)
		-- Players can join before this runs, and PlayerAdded doesn't fire for them.
		for _, player in Players:GetPlayers() do
			playerJoined:fire(player)
		end
	end,

	getPlayers = function()
		return Players:GetPlayers()
	end,

	getTeam = function(userId)
		return { userId }
	end,

	getClassId = function(_userId)
		return "Survivor"
	end,

	isAway = function(_userId)
		return false
	end,

	finish = function(winners)
		print(`Match finished with {#winners} winners`)
	end,

	playerJoined = playerJoined,
	playerAway = playerAway,
}

return Match
