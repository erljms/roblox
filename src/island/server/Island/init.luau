--!strict
-- Generates the island and answers questions about places on it.
-- Stand-in: Phase 2 replaces the insides. The functions must keep matching Contracts.Island.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)
local FlatGround = require(ReplicatedStorage.Shared.FlatGround)

local Island: Contracts.Island = {
	start = function()
		FlatGround.build(Color3.fromRGB(90, 140, 70))
	end,

	getArea = function(_position)
		return "Low"
	end,

	getSpawnPoints = function()
		return { CFrame.new(0, 5, 0) }
	end,

	getResourceSpots = function(_kind)
		return {}
	end,

	getLandslideAreas = function()
		return {}
	end,

	getShopSpot = function()
		return CFrame.new(60, 0, 0)
	end,

	isInCave = function(_position)
		return false
	end,

	canBuildAt = function(_position)
		return true
	end,

	isLandslideRisk = function(_position)
		return false
	end,
}

return Island
