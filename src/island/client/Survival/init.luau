--!strict
-- Starts the survival screens: the bars, being knocked down, watching others, and day and night.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local Ui = require(Shared:WaitForChild("Ui"))

local Bars = require(script:WaitForChild("Bars"))
local DownScreen = require(script:WaitForChild("DownScreen"))
local Sky = require(script:WaitForChild("Sky"))
local TestButtons = require(script:WaitForChild("TestButtons"))
local WatchScreen = require(script:WaitForChild("WatchScreen"))

local SurvivalScreens = {}

-- Resetting would cost a life by accident.
local function turnOffReset()
	-- Roblox isn't ready for this right away.
	while not pcall(function()
		StarterGui:SetCore("ResetButtonCallback", false)
	end) do
		task.wait(1)
	end
end

function SurvivalScreens.start()
	task.spawn(turnOffReset)
	Sky.start()

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local screen = Ui.screen("Survival", playerGui)
	Bars.start(screen)
	DownScreen.start(screen)
	WatchScreen.start(screen)
	if Debug.enabled then
		TestButtons.start(screen, Ui.topBar("MatchTopBar", playerGui))
	end
end

return SurvivalScreens
