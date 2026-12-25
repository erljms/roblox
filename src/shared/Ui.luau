--!strict
-- Building blocks for our screens, so the lobby and island look the same. Client only.

local Workspace = game:GetService("Workspace")

local Ui = {}

Ui.colors = {
	panel = Color3.fromRGB(28, 36, 44),
	row = Color3.fromRGB(44, 55, 66),
	text = Color3.fromRGB(240, 243, 245),
	faint = Color3.fromRGB(170, 182, 192),
	main = Color3.fromRGB(60, 150, 105),
	warning = Color3.fromRGB(190, 85, 65),
	quiet = Color3.fromRGB(70, 84, 98),
}

-- Screens are laid out for this height and shrink or grow with the real one.
local DESIGN_HEIGHT = 720
-- Smaller than this and buttons get hard to tap.
local MIN_SCALE = 0.75
local MAX_SCALE = 1.25

local function round(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = parent
end

function Ui.screen(name: string, parent: Instance): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = name
	screen.ResetOnSpawn = false
	screen.Parent = parent
	return screen
end

-- A row for buttons beside Roblox's own ones at the very top. The chat covers the top left of the normal
-- screen, and nothing of ours can go above it. Asking for the same name again gives the same row, so several
-- systems can add buttons to it.
function Ui.topBar(name: string, parent: Instance): Frame
	local existing = parent:FindFirstChild(name)
	if existing then
		return existing:FindFirstChild("Buttons") :: Frame
	end
	local screen = Ui.screen(name, parent)
	screen.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets

	local bar = Instance.new("Frame")
	bar.Name = "Buttons"
	bar.BackgroundTransparency = 1
	bar.Size = UDim2.fromScale(1, 1)
	bar.Parent = screen

	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = bar

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 8)
	padding.Parent = bar
	return bar
end

-- Keeps a panel readable on every screen size. Put it on each top-level panel.
function Ui.scale(panel: GuiObject)
	local scale = Instance.new("UIScale")
	scale.Parent = panel

	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local function update()
		scale.Scale = math.clamp(camera.ViewportSize.Y / DESIGN_HEIGHT, MIN_SCALE, MAX_SCALE)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	update()
end

-- A box that stacks what's inside it and grows to fit.
function Ui.panel(name: string, width: number, parent: Instance): Frame
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.Size = UDim2.fromOffset(width, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = Ui.colors.panel
	panel.BackgroundTransparency = 0.1
	panel.BorderSizePixel = 0
	panel.Parent = parent
	round(panel)

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 12)
	padding.PaddingBottom = UDim.new(0, 12)
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.Parent = panel

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = panel
	return panel
end

function Ui.text(text: string, size: number, order: number, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Font = Enum.Font.GothamMedium
	label.TextSize = size
	label.TextColor3 = Ui.colors.text
	label.TextWrapped = true
	label.LayoutOrder = order
	label.Text = text
	label.Parent = parent
	return label
end

function Ui.button(
	text: string,
	color: Color3,
	order: number,
	parent: Instance,
	onPress: () -> ()
): TextButton
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, 0, 0, 52)
	button.BackgroundColor3 = color
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.TextSize = 20
	button.TextColor3 = Ui.colors.text
	button.LayoutOrder = order
	button.Text = text
	button.Parent = parent
	round(button)
	button.Activated:Connect(function()
		onPress()
	end)
	return button
end

-- A button for the top bar, as wide as its text.
function Ui.topBarButton(
	text: string,
	color: Color3,
	order: number,
	bar: Frame,
	onPress: () -> ()
): TextButton
	local button = Ui.button(text, color, order, bar, onPress)
	button.Size = UDim2.fromOffset(0, 44)
	button.AutomaticSize = Enum.AutomaticSize.X
	button.TextSize = 17

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 14)
	padding.PaddingRight = UDim.new(0, 14)
	padding.Parent = button
	return button
end

-- A line with a name on the left and room for buttons on the right.
function Ui.row(text: string, order: number, parent: Instance): Frame
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 52)
	row.BackgroundColor3 = Ui.colors.row
	row.BorderSizePixel = 0
	row.LayoutOrder = order
	row.Parent = parent
	round(row)

	local label = Ui.text(text, 18, 0, row)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Position = UDim2.fromOffset(12, 0)
	label.Size = UDim2.new(1, -124, 1, 0)
	label.TextWrapped = false
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.TextXAlignment = Enum.TextXAlignment.Left
	return row
end

function Ui.clearRows(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

return Ui
