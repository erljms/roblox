--!strict
-- Client entry point: runs once for each player when they join.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

if Config.Debug then
	print("Client started")
end
