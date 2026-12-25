--!strict
-- Island client entry point: runs once for each player when they join.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Wait for each one: on a slow connection this can run before they have all arrived.
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local MatchScreen = require(script.Parent:WaitForChild("Match"))

MatchScreen.start()

if Debug.enabled then
	print("Island client started")
end
