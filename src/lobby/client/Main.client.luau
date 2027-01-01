--!strict
-- Lobby client entry point: runs once for each player when they join.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Wait for each one: on a slow connection this can run before they have all arrived.
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local LobbyState = require(Shared:WaitForChild("LobbyState"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))
local Cards = require(script.Parent:WaitForChild("Cards"))
local ClassPanel = require(script.Parent:WaitForChild("ClassPanel"))
local ClassPictures = require(script.Parent:WaitForChild("ClassPictures"))
local Corners = require(script.Parent:WaitForChild("Corners"))
local LobbyDock = require(script.Parent:WaitForChild("LobbyDock"))
local Rain = require(script.Parent:WaitForChild("Rain"))
local TeamPanel = require(script.Parent:WaitForChild("TeamPanel"))
local TestButton = require(script.Parent:WaitForChild("TestButton"))

local requestRemote = Remotes.get("LobbyRequest")

local function send(action: LobbyState.LobbyAction, target: (number | string)?)
	requestRemote:FireServer(action, target)
end

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local screen = Ui.screen("Lobby", playerGui)
local dock = LobbyDock.new(screen)
local cards = Cards.new(screen, playerGui, send)
local teamPanel: TeamPanel.TeamPanel
local classPanel: ClassPanel.ClassPanel

-- One panel at a time. A phone has no room for more, or for the picture buttons beside it.
local function show(name: "Team" | "Classes" | nil)
	teamPanel.setOpen(name == "Team")
	classPanel.setOpen(name == "Classes")
	dock.setShown(name == nil)
	cards.setPanelOpen(name ~= nil)
	-- The thumbstick and the jump button would lie on the panel and catch its taps.
	GuiService.TouchControlsEnabled = name == nil
end
local function close()
	show(nil)
end
local function showTeam()
	show("Team")
end

teamPanel = TeamPanel.new(screen, send, close)
classPanel = ClassPanel.new(screen, send, close)
local corners = Corners.new(screen, playerGui, showTeam)
dock.add("👥", "Team", showTeam)
local setClassPicture = dock.add(ClassPictures.of("Survivor"), "Classes", function()
	show("Classes")
end)
if Debug.enabled then
	TestButton.start(screen, function()
		send("TestMoney")
	end)
end

Remotes.get("LobbyState").OnClientEvent:Connect(function(state: LobbyState.LobbyState)
	teamPanel.update(state)
	classPanel.update(state)
	cards.update(state)
	corners.update(state)
	setClassPicture(ClassPictures.of(state.profile.class))
	if state.traveling then
		close()
	end
end)
Remotes.get("LobbyNotice").OnClientEvent:Connect(cards.showNotice)
Rain.start()

if Debug.enabled then
	print("Lobby client started")
end
