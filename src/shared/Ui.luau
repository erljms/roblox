--!strict
-- Building blocks for our screens, so the lobby and island look the same. Client only.

local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local PhoneLayout = require(script.Parent:WaitForChild("PhoneLayout"))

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

-- Room at both ends of the row at the top, between its buttons, and beside the text in them.
local BAR_LEFT = 8
local BAR_GAP = 8
local BAR_TEXT_SIDE = 14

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

-- How wide the buttons in the row at the top are before they shrink.
local function barWidths(bar: Frame): { number }
	local widths: { number } = {}
	for _, button in bar:GetChildren() do
		if button:IsA("TextButton") and button.Visible then
			local text = TextService:GetTextSize(
				button.Text,
				button.TextSize,
				button.Font,
				Vector2.new(math.huge, math.huge)
			)
			table.insert(widths, math.ceil(text.X) + 2 * BAR_TEXT_SIDE)
		end
	end
	return widths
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
	bar.AnchorPoint = Vector2.new(0, 0.5)
	bar.Position = UDim2.fromScale(0, 0.5)
	bar.Parent = screen

	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, BAR_GAP)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = bar

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, BAR_LEFT)
	padding.Parent = bar

	-- Not all buttons fit on a phone, so the row shrinks. This never uses the size on the screen: that changes with
	-- the scale, and text rounds to whole sizes, so the row could change its own size without end.
	local scale = Instance.new("UIScale")
	scale.Parent = bar
	local function fit()
		local needed = PhoneLayout.rowWidth(barWidths(bar), BAR_GAP, BAR_LEFT)
		scale.Scale = PhoneLayout.fit(needed, screen.AbsoluteSize.X)
	end
	list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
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
		scale.Scale = PhoneLayout.scale(camera.ViewportSize.Y)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	update()
end

local function followSize(screen: ScreenGui, update: () -> ())
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	update()
end

local function usesTouch(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

-- Puts something at the right of the screen: right above the jump button when touch is used, or else at `height`, a
-- share of the screen. Call it again when that changes.
function Ui.placeAtRight(panel: GuiObject, screen: ScreenGui, isTouch: boolean, height: number)
	local size = screen.AbsoluteSize
	panel.AnchorPoint = Vector2.new(1, if isTouch then 1 else 0.5)
	panel.Position = if isTouch
		then UDim2.new(1, -12, 1, -PhoneLayout.aboveJump(size.X, size.Y))
		else UDim2.new(1, -12, height, 0)
end

-- Puts the lower end of something in the middle, above the picture buttons. `extra` is more room, before scaling.
-- Call it again when the screen changes.
function Ui.placeAboveDock(panel: GuiObject, isTouch: boolean, extra: number)
	local camera = Workspace.CurrentCamera
	if camera then
		local scale = PhoneLayout.scale(camera.ViewportSize.Y)
		local room = PhoneLayout.aboveDock(isTouch, scale) + extra * scale
		panel.AnchorPoint = Vector2.new(0.5, 1)
		panel.Position = UDim2.new(0.5, 0, 1, -room)
	end
end

-- Puts a panel in the middle, and on a phone above the bars. A list in it gets the height it wants, or what fits.
-- `others` is the height of everything else in the panel.
function Ui.placeInMiddle(
	panel: GuiObject,
	screen: ScreenGui,
	list: GuiObject?,
	others: number,
	wanted: number
)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	followSize(screen, function()
		panel.Position = UDim2.new(0.5, 0, 0.5, if usesTouch() then -PhoneLayout.BARS / 2 else 0)
		local camera = Workspace.CurrentCamera
		if list and camera then
			local scale = PhoneLayout.scale(camera.ViewportSize.Y)
			local height = PhoneLayout.listHeight(screen.AbsoluteSize.Y, scale, others, wanted)
			list.Size = UDim2.new(1, 0, 0, height)
		end
	end)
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
	padding.PaddingLeft = UDim.new(0, BAR_TEXT_SIDE)
	padding.PaddingRight = UDim.new(0, BAR_TEXT_SIDE)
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
