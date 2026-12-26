--!strict
-- The radio: a small panel with what the server told this player. It opens by itself for a moment when there is
-- news, and with a button for everyone who has a radio.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Money"))
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Forecast = require(Shared:WaitForChild("Money"):WaitForChild("Forecast"))
local Messages = require(Shared:WaitForChild("Money"):WaitForChild("Messages"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local BagData = require(script.Parent.Parent:WaitForChild("Inventory"):WaitForChild("BagData"))

local RadioScreen = {}

-- Narrower on a phone, so it ends where the messages about the weather start.
local WIDTH, PHONE_WIDTH = 270, 225
-- In Studio the buttons that jump to places are at the left.
local LEFT = if Debug.enabled and RunService:IsStudio() then 150 else 12
local POPUP_SECONDS = 12
local POPUP_AFTER = 8
local UPDATE_SECONDS = 1

local player = Players.LocalPlayer
local news: Forecast.News? = nil
-- Counts every opening and closing, so an old popup doesn't close a panel that was opened after it.
local latest = 0

local panel: Frame
local label: TextLabel
local isCovered: () -> boolean
local makeRoom: () -> ()

local function refresh()
	label.Text = Forecast.describe(news, Workspace:GetServerTimeNow())
end

function RadioScreen.isOpen(): boolean
	return panel.Visible
end

function RadioScreen.close()
	latest += 1
	panel.Visible = false
end

local function open()
	latest += 1
	refresh()
	panel.Visible = true
end

local function popUp()
	if panel.Visible then
		-- It stays as long as the player wants, because they opened it.
		refresh()
		return
	end
	-- Big messages about the weather go first, because they cover the same place on a phone.
	latest += 1
	local waiting = latest
	task.wait(POPUP_AFTER)
	while latest == waiting and isCovered() do
		task.wait(UPDATE_SECONDS)
	end
	if latest ~= waiting or news == nil then
		return
	end
	open()
	local mine = latest
	task.wait(POPUP_SECONDS)
	if latest == mine then
		RadioScreen.close()
	end
end

local function onNews(new: Forecast.News?, isUsing: boolean)
	local isNew = new ~= nil and not Forecast.isSame(news, new)
	news = new
	refresh()
	if isUsing then
		makeRoom()
		open()
	elseif isNew then
		popUp()
	end
end

local function addButton(topBar: Frame)
	local button = Ui.topBarButton("Radyo", Ui.colors.main, 0, topBar, function()
		if panel.Visible then
			RadioScreen.close()
		else
			makeRoom()
			open()
		end
	end)
	local function update()
		local isAlive = player:GetAttribute("LifeState") == "Alive"
		button.Visible = isAlive and BagData.count(Config.radio.item) > 0
	end
	BagData.changed:connect(update)
	player:GetAttributeChangedSignal("LifeState"):Connect(update)
	update()
end

-- `isOtherOpen` says when another screen has the radio's place, and `closeOthers` frees it.
function RadioScreen.start(
	screen: ScreenGui,
	topBar: Frame,
	isOtherOpen: () -> boolean,
	closeOthers: () -> ()
)
	isCovered, makeRoom = isOtherOpen, closeOthers
	panel = Ui.panel("Radio", if DeviceSpeed.isPhone() then PHONE_WIDTH else WIDTH, screen)
	panel.AnchorPoint = Vector2.new(0, 0.5)
	-- Between the chat and the bars, or the thumbstick on a phone.
	panel.Position = UDim2.new(0, LEFT, if DeviceSpeed.isPhone() then 0.4 else 0.6, 0)
	panel.Visible = false
	Ui.scale(panel)
	label = Ui.text("", 17, 1, panel)
	label.TextXAlignment = Enum.TextXAlignment.Left
	local closeButton = Ui.button("Close", Ui.colors.quiet, 2, panel, RadioScreen.close)
	closeButton.Size = UDim2.new(1, 0, 0, 44)
	closeButton.TextSize = 16

	addButton(topBar)
	Remotes.get(Messages.news).OnClientEvent:Connect(onNews)
	task.spawn(function()
		while true do
			task.wait(UPDATE_SECONDS)
			if panel.Visible then
				refresh()
			end
		end
	end)
end

return RadioScreen
