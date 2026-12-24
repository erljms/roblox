--!strict
-- Server entry point: runs once when the game server starts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

if Config.Debug then
	print("Server started")
end
