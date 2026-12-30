--!strict
-- Island client entry point: runs once for each player when they join.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Wait for each one: on a slow connection this can run before they have all arrived.
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local BuildingScreens = require(script.Parent:WaitForChild("Building"))
local ClassEffects = require(script.Parent:WaitForChild("Classes"))
local InventoryScreens = require(script.Parent:WaitForChild("Inventory"))
local MatchScreen = require(script.Parent:WaitForChild("Match"))
local MoneyScreens = require(script.Parent:WaitForChild("Money"))
local SurvivalScreens = require(script.Parent:WaitForChild("Survival"))
local WeatherScreens = require(script.Parent:WaitForChild("Typhoon"))

MatchScreen.start()
ClassEffects.start()
BuildingScreens.start()
InventoryScreens.start()
SurvivalScreens.start()
WeatherScreens.start()
MoneyScreens.start()

if Debug.enabled then
	print("Island client started")
end
