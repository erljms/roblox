--!strict
-- Starts the survival screens: the bars, being knocked down, watching others, and day and night.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local Building = script.Parent:WaitForChild("Building")
local BaulScreen = require(Building:WaitForChild("BaulScreen"))
local BuildScreen = require(Building:WaitForChild("BuildScreen"))
local HammerScreen = require(Building:WaitForChild("HammerScreen"))
local BagScreen = require(script.Parent:WaitForChild("Inventory"):WaitForChild("BagScreen"))

local Bars = require(script:WaitForChild("Bars"))
local DownScreen = require(script:WaitForChild("DownScreen"))
local Sky = require(script:WaitForChild("Sky"))
local TestButtons = require(script:WaitForChild("TestButtons"))
local WatchScreen = require(script:WaitForChild("WatchScreen"))

local SurvivalScreens = {}

local CHECK_SECONDS = 0.1

-- Resetting would cost a life by accident.
local function turnOffReset()
	-- Roblox isn't ready for this right away.
	while not pcall(function()
		StarterGui:SetCore("ResetButtonCallback", false)
	end) do
		task.wait(1)
	end
end

-- Someone who is knocked down or dead can't use the bag or build, and those screens would cover ours.
local function keepOthersClosed()
	while true do
		local state = Players.LocalPlayer:GetAttribute("LifeState")
		if state ~= nil and state ~= "Alive" then
			if BagScreen.isOpen() then
				BagScreen.close()
			end
			if BuildScreen.isOpen() then
				BuildScreen.close()
			end
			if HammerScreen.isOpen() then
				HammerScreen.close()
			end
			-- Doesn't tell whether it is open, and closing it again does no harm.
			BaulScreen.close()
		end
		task.wait(CHECK_SECONDS)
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
	task.spawn(keepOthersClosed)
	Remotes.get("MatchResult").OnClientEvent:Connect(function()
		-- The result is all that matters now.
		screen.Enabled = false
	end)
	if Debug.enabled then
		TestButtons.start(screen, Ui.topBar("MatchTopBar", playerGui))
	end
end

return SurvivalScreens
