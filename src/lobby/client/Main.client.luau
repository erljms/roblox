--!strict
-- Lobby client entry point: runs once for each player when they join.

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
local TeamPanel = require(script.Parent:WaitForChild("TeamPanel"))

local requestRemote = Remotes.get("LobbyRequest")

local function send(action: LobbyState.LobbyAction, target: (number | string)?)
	requestRemote:FireServer(action, target)
end

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local screen = Ui.screen("Lobby", playerGui)
local topBar = Ui.topBar("LobbyTopBar", playerGui)
-- On a phone there is no room for both panels.
local classPanel: ClassPanel.ClassPanel
local teamPanel = TeamPanel.new(screen, topBar, send, function()
	classPanel.close()
end)
classPanel = ClassPanel.new(screen, topBar, send, teamPanel.close)
local cards = Cards.new(screen, send)

Remotes.get("LobbyState").OnClientEvent:Connect(function(state: LobbyState.LobbyState)
	teamPanel.update(state)
	classPanel.update(state)
	cards.update(state)
end)
Remotes.get("LobbyNotice").OnClientEvent:Connect(cards.showNotice)

if Debug.enabled then
	print("Lobby client started")
end
