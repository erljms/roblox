--!strict
-- Lobby server entry point: runs once when a lobby server starts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local FlatGround = require(ReplicatedStorage.Shared.FlatGround)

FlatGround.build(Color3.fromRGB(150, 120, 90))

if Debug.enabled then
	print("Lobby server started")
end
