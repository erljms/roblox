--!strict
-- The day and the money, together at the top of the screen. On a phone they make room for bigger panels.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Ui = require(Shared:WaitForChild("Ui"))

local TopLabels = {}

TopLabels.TOP = 8

local HEIGHT = 30
local SIDE = 16
local GAP = 22

local hiding: { GuiObject } = {}
local panels: { GuiObject } = {}
local pill: Frame?

local function update()
	local isCovered = false
	if DeviceSpeed.isPhone() then
		for _, panel in panels do
			isCovered = isCovered or panel.Visible
		end
	end
	for _, thing in hiding do
		thing.Visible = not isCovered
	end
end

-- This hides while a big panel is open on a phone.
function TopLabels.hideWithPanels(thing: GuiObject)
	table.insert(hiding, thing)
	update()
end

local function makePill(): Frame
	local screen = Ui.screen("TopLabels", Players.LocalPlayer:WaitForChild("PlayerGui"))
	local made = Instance.new("Frame")
	made.Name = "Pill"
	made.AnchorPoint = Vector2.new(0.5, 0)
	made.Position = UDim2.new(0.5, 0, 0, TopLabels.TOP)
	made.Size = UDim2.fromOffset(0, HEIGHT)
	made.AutomaticSize = Enum.AutomaticSize.X
	made.BackgroundColor3 = Ui.colors.panel
	made.BackgroundTransparency = 0.2
	made.BorderSizePixel = 0
	made.Parent = screen
	Ui.scale(made)

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = made
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, SIDE)
	padding.PaddingRight = UDim.new(0, SIDE)
	padding.Parent = made
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, GAP)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = made

	pill = made
	TopLabels.hideWithPanels(made)
	return made
end

-- A text in the pill, as wide as its words.
function TopLabels.addText(order: number): TextLabel
	local label = Ui.text("", 18, order, pill or makePill())
	label.Font = Enum.Font.GothamBold
	label.TextWrapped = false
	label.Size = UDim2.fromOffset(0, HEIGHT)
	label.AutomaticSize = Enum.AutomaticSize.X
	return label
end

-- The labels hide while this panel is open on a phone, where it reaches the top of the screen.
function TopLabels.makeRoomFor(panel: GuiObject)
	table.insert(panels, panel)
	panel:GetPropertyChangedSignal("Visible"):Connect(update)
	update()
end

-- For the end of the match.
function TopLabels.hide()
	local screen = pill and pill.Parent
	if screen and screen:IsA("ScreenGui") then
		screen.Enabled = false
	end
end

return TopLabels
