--!strict
-- Starts the building screens and makes sure only one is open at a time.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local BaulScreen = require(script:WaitForChild("BaulScreen"))
local BuildScreen = require(script:WaitForChild("BuildScreen"))
local HammerScreen = require(script:WaitForChild("HammerScreen"))
local OwnHouse = require(script:WaitForChild("OwnHouse"))
local TestButtons = require(script:WaitForChild("TestButtons"))

local BuildingScreens = {}

local NOTICE_SECONDS = 3
-- Only for the team that owns the piece. The server refuses others, this only hides the button.
local TEAM_PROMPTS = { Lock = true, Baul = true }

local function closeAll()
	BuildScreen.close()
	HammerScreen.close()
	BaulScreen.close()
end

local function toggle(screen: { isOpen: () -> boolean, open: () -> () })
	local wasOpen = screen.isOpen()
	closeAll()
	-- Survival sets this. The server refuses to build for anyone who is knocked down or dead.
	local isAlive = Players.LocalPlayer:GetAttribute("LifeState") == "Alive"
	if not wasOpen and isAlive then
		screen.open()
	end
end

local function startNotices(screen: ScreenGui)
	local box = Ui.panel("Notice", 420, screen)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.32)
	box.Visible = false
	Ui.scale(box)
	local label = Ui.text("", 18, 1, box)

	local latest = 0
	Remotes.get("BuildNotice").OnClientEvent:Connect(function(text: string)
		HammerScreen.stopRepairing()
		latest += 1
		local mine = latest
		label.Text = text
		box.Visible = true
		task.wait(NOTICE_SECONDS)
		if latest == mine then
			box.Visible = false
		end
	end)
end

function BuildingScreens.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local screen = Ui.screen("Building", playerGui)
	BuildScreen.start(screen)
	HammerScreen.start(screen)
	BaulScreen.start(screen, closeAll)
	startNotices(screen)

	local topBar = Ui.topBar("MatchTopBar", playerGui)
	Ui.topBarButton("Build", Ui.colors.main, -2, topBar, function()
		toggle(BuildScreen)
	end)
	Ui.topBarButton("Martilyo", Ui.colors.main, -1, topBar, function()
		toggle(HammerScreen)
	end)
	if Debug.enabled then
		TestButtons.start(screen, topBar)
	end

	UserInputService.InputBegan:Connect(function(input, wasUsed)
		if not wasUsed and input.KeyCode == Enum.KeyCode.B then
			toggle(BuildScreen)
		end
	end)
	ProximityPromptService.PromptShown:Connect(function(prompt)
		local model = prompt:FindFirstAncestorOfClass("Model")
		if TEAM_PROMPTS[prompt.Name] and model and not OwnHouse.owns(model) then
			prompt.Enabled = false
		end
	end)
end

return BuildingScreens
