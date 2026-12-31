--!strict
-- The picture buttons at the bottom of the screen: Bag, Build, Martilyo and Radyo. Each system adds its own.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local PhoneLayout = require(Shared:WaitForChild("PhoneLayout"))
local Ui = require(Shared:WaitForChild("Ui"))

local TopLabels = require(script.Parent:WaitForChild("TopLabels"))

export type Slot = {
	icon: string,
	name: string,
	-- The key that does the same on a computer.
	key: string?,
	order: number,
	press: () -> (),
	isOpen: () -> boolean,
}

local Dock = {}

local UPDATE_SECONDS = 0.1
local OPEN_COLOR = Color3.fromRGB(47, 122, 85)
local OPEN_LINE = Color3.fromRGB(95, 211, 154)
local PRESS = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)

local player = Players.LocalPlayer
local screen: ScreenGui?
local row: Frame
local list: UIListLayout
local isHidden = false

type Made = {
	slot: Slot,
	button: TextButton,
	line: UIStroke,
	icon: TextLabel,
	name: TextLabel,
	badge: TextLabel?,
}
local slots: { Made } = {}

local function arrange()
	local gui = screen
	local camera = Workspace.CurrentCamera
	if gui == nil or camera == nil then
		return
	end
	local isPhone = DeviceSpeed.isPhone()
	local size = PhoneLayout.dock(isPhone)
	local count = 0
	for _, made in slots do
		made.button.Size = UDim2.fromOffset(size.slot, size.slot)
		made.icon.TextSize = if isPhone then 26 else 34
		made.name.TextSize = if isPhone then 12 else 13
		if made.badge then
			made.badge.Visible = not isPhone
		end
		if made.button.Visible then
			count += 1
		end
	end
	list.Padding = UDim.new(0, size.gap)
	local scale = PhoneLayout.scale(camera.ViewportSize.Y)
	local middle = PhoneLayout.dockMiddle(gui.AbsoluteSize.X, scale, isPhone, count)
	row.Position = UDim2.new(0, middle, 1, -size.bottom)
end

-- Someone who is knocked down or out can't use any of these, and their card is at the same place.
local function updateLife()
	local state = player:GetAttribute("LifeState")
	if screen then
		screen.Enabled = not isHidden and (state == nil or state == "Alive")
	end
end

local function showOpen()
	while true do
		for _, made in slots do
			local isOpen = made.slot.isOpen()
			made.button.BackgroundColor3 = if isOpen then OPEN_COLOR else Ui.colors.panel
			made.line.Color = if isOpen then OPEN_LINE else Color3.new(1, 1, 1)
			made.line.Transparency = if isOpen then 0 else 0.8
		end
		task.wait(UPDATE_SECONDS)
	end
end

local function start(): ScreenGui
	local gui = Ui.screen("Dock", player:WaitForChild("PlayerGui"))
	-- Behind the panels, which can reach it in a low window.
	gui.DisplayOrder = -1
	row = Instance.new("Frame")
	row.Name = "Slots"
	row.BackgroundTransparency = 1
	row.AnchorPoint = Vector2.new(0.5, 1)
	row.AutomaticSize = Enum.AutomaticSize.XY
	row.Parent = gui
	Ui.scale(row)
	list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row

	screen = gui
	-- On a phone the big panels need this room.
	TopLabels.hideWithPanels(row)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	DeviceSpeed.changed(arrange)
	player:GetAttributeChangedSignal("LifeState"):Connect(updateLife)
	updateLife()
	task.spawn(showOpen)
	return gui
end

local function label(text: string, height: number, y: number, parent: Instance): TextLabel
	local made = Ui.text(text, 13, 1, parent)
	made.AutomaticSize = Enum.AutomaticSize.None
	made.Size = UDim2.fromScale(1, height)
	made.Position = UDim2.fromScale(0, y)
	made.TextWrapped = false
	return made
end

local function addBadge(key: string, button: TextButton): TextLabel
	local badge = Ui.text(key, 13, 1, button)
	badge.AutomaticSize = Enum.AutomaticSize.None
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(1, -4, 0, 4)
	badge.Size = UDim2.fromOffset(22, 20)
	badge.Font = Enum.Font.GothamBold
	badge.TextColor3 = Ui.colors.panel
	badge.BackgroundColor3 = Ui.colors.text
	badge.BackgroundTransparency = 0
	badge.ZIndex = 2
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = badge
	return badge
end

-- Returns a function that shows or hides the button.
function Dock.add(slot: Slot): (isShown: boolean) -> ()
	if screen == nil then
		start()
	end
	local iconScale = Instance.new("UIScale")
	local pop = TweenService:Create(iconScale, PRESS, { Scale = 0.8 })
	local button = Ui.button("", Ui.colors.panel, slot.order, row, function()
		iconScale.Scale = 1
		pop:Play()
		slot.press()
	end)
	button.Name = slot.name
	button.BackgroundTransparency = 0.15

	local line = Instance.new("UIStroke")
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.Thickness = 2
	line.Parent = button

	local made: Made = {
		slot = slot,
		button = button,
		line = line,
		icon = label(slot.icon, 0.6, 0.06, button),
		name = label(slot.name, 0.26, 0.68, button),
		badge = if slot.key then addBadge(slot.key, button) else nil,
	}
	-- Scaled around its middle.
	made.icon.AnchorPoint = Vector2.new(0.5, 0.5)
	made.icon.Position = UDim2.fromScale(0.5, 0.36)
	iconScale.Parent = made.icon
	made.name.Font = Enum.Font.GothamBold
	table.insert(slots, made)
	arrange()
	return function(isShown)
		button.Visible = isShown
		arrange()
	end
end

-- For the end of the match.
function Dock.hide()
	isHidden = true
	updateLife()
end

return Dock
