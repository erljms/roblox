--!strict
-- Starts the money label, the store and the radio, and makes sure the store isn't open with another screen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Messages = require(Shared:WaitForChild("Money"):WaitForChild("Messages"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local Building = script.Parent:WaitForChild("Building")
local BaulScreen = require(Building:WaitForChild("BaulScreen"))
local BuildScreen = require(Building:WaitForChild("BuildScreen"))
local HammerScreen = require(Building:WaitForChild("HammerScreen"))
local BagScreen = require(script.Parent:WaitForChild("Inventory"):WaitForChild("BagScreen"))

local Balance = require(script:WaitForChild("Balance"))
local RadioScreen = require(script:WaitForChild("RadioScreen"))
local StoreScreen = require(script:WaitForChild("StoreScreen"))
local TestButtons = require(script:WaitForChild("TestButtons"))

local MoneyScreens = {}

local CHECK_SECONDS = 0.1

local function closeOthers()
	BagScreen.close()
	BuildScreen.close()
	HammerScreen.close()
	BaulScreen.close()
end

-- On a phone there is no room for the radio beside these.
local function coversRadio(): boolean
	return DeviceSpeed.isPhone()
		and (
			BagScreen.isOpen()
			or BuildScreen.isOpen()
			or BaulScreen.isOpen()
			or StoreScreen.isOpen()
		)
end

local function makeRoomForRadio()
	if coversRadio() then
		closeOthers()
		StoreScreen.close()
	end
end

-- The other screens don't know about the store, so it closes itself when one of them opens.
local function watch()
	while true do
		task.wait(CHECK_SECONDS)
		local state = Players.LocalPlayer:GetAttribute("LifeState")
		local isDown = state ~= nil and state ~= "Alive"
		if RadioScreen.isOpen() and coversRadio() then
			RadioScreen.close()
		end
		if isDown then
			RadioScreen.close()
		end
		if
			StoreScreen.isOpen()
			and (
				isDown
				or StoreScreen.isTooFar()
				or BagScreen.isOpen()
				or BuildScreen.isOpen()
				or HammerScreen.isOpen()
			)
		then
			StoreScreen.close()
		end
	end
end

function MoneyScreens.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local screen = Ui.screen("Money", playerGui)
	local topBar = Ui.topBar("MatchTopBar", playerGui)
	local showNotice = Balance.start(screen)
	StoreScreen.start(screen, closeOthers)
	RadioScreen.start(screen, topBar, coversRadio, makeRoomForRadio)
	if Debug.enabled then
		TestButtons.start(screen, topBar)
	end

	Remotes.get(Messages.notice).OnClientEvent:Connect(function(text: string)
		if StoreScreen.isOpen() then
			StoreScreen.say(text)
		else
			showNotice(text)
		end
	end)
	Remotes.get("MatchResult").OnClientEvent:Connect(function()
		-- The result is all that matters now.
		screen.Enabled = false
	end)
	task.spawn(watch)
end

return MoneyScreens
