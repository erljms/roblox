--!strict
-- Starts the gathering button, the bag and crafting.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local Building = script.Parent:WaitForChild("Building")
local BaulScreen = require(Building:WaitForChild("BaulScreen"))
local BuildScreen = require(Building:WaitForChild("BuildScreen"))
local HammerScreen = require(Building:WaitForChild("HammerScreen"))

local Dock = require(script.Parent:WaitForChild("Dock"))
local NoticeArea = require(script.Parent:WaitForChild("NoticeArea"))

local BagData = require(script:WaitForChild("BagData"))
local BagScreen = require(script:WaitForChild("BagScreen"))
local Gather = require(script:WaitForChild("Gather"))
local SwingView = require(script:WaitForChild("SwingView"))
local TestButtons = require(script:WaitForChild("TestButtons"))

local InventoryScreens = {}

local NOTICE_SECONDS = 3

local function isBuilding(): boolean
	return BuildScreen.isOpen() or HammerScreen.isOpen()
end

local function toggleBag()
	if BagScreen.isOpen() then
		BagScreen.close()
		return
	end
	BuildScreen.close()
	HammerScreen.close()
	BaulScreen.close()
	BagScreen.open()
end

local function startNotices()
	local show = NoticeArea.addText("BagNotice", 2)
	Remotes.get("BagNotice").OnClientEvent:Connect(function(text: string)
		show(text, NOTICE_SECONDS)
	end)
end

function InventoryScreens.start()
	-- Roblox's own item bar would let players put away the tool they are swinging.
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local screen = Ui.screen("Inventory", playerGui)
	BagData.start()
	BagScreen.start(screen, isBuilding)
	Gather.start(screen, function()
		return isBuilding() or BagScreen.isOpen() or BaulScreen.isOpen()
	end)
	SwingView.start()
	startNotices()

	Dock.add({
		icon = "🎒",
		name = "Bag",
		key = "C",
		order = 1,
		press = toggleBag,
		isOpen = BagScreen.isOpen,
	})
	if Debug.enabled then
		TestButtons.start(screen, Ui.topBar("MatchTopBar", playerGui))
	end
	UserInputService.InputBegan:Connect(function(input, wasUsed)
		if not wasUsed and input.KeyCode == Enum.KeyCode.C then
			toggleBag()
		end
	end)
end

return InventoryScreens
