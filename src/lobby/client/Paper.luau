--!strict
-- The wood-and-paper look of the lobby: panels, text, buttons, and how a panel pops open. Only for the lobby. The island
-- has its own look in shared/Ui.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PhoneLayout = require(Shared:WaitForChild("PhoneLayout"))

local Paper = {}

Paper.colors = {
	paper = Color3.fromRGB(234, 217, 176),
	card = Color3.fromRGB(246, 235, 203),
	wood = Color3.fromRGB(122, 78, 43),
	edge = Color3.fromRGB(185, 143, 94),
	text = Color3.fromRGB(62, 40, 23),
	faint = Color3.fromRGB(107, 74, 44),
	green = Color3.fromRGB(79, 122, 58),
	red = Color3.fromRGB(169, 67, 43),
	gray = Color3.fromRGB(133, 115, 90),
	money = Color3.fromRGB(138, 59, 18),
	onButton = Color3.fromRGB(255, 248, 226),
	barBack = Color3.fromRGB(201, 177, 130),
}
Paper.FONT = Enum.Font.PatrickHand
-- Inside a panel, from its edge to what is in it, and between the things in it.
Paper.PADDING = 14
Paper.GAP = 8
Paper.HEADER = 40

local PRESS = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)
local OPEN = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local OPEN_FROM, PRESSED = 0.8, 0.94

local colors = Paper.colors

function Paper.round(radius: number, parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

function Paper.stroke(color: Color3, thickness: number, parent: Instance): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
	return stroke
end

-- A sheet of paper in a wooden frame. It stacks what's inside it and grows to fit.
function Paper.panel(name: string, width: number, parent: Instance): Frame
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.Size = UDim2.fromOffset(width, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = colors.paper
	panel.BorderSizePixel = 0
	-- So a tap on the paper doesn't reach the game behind it.
	panel.Active = true
	panel.Parent = parent
	Paper.round(10, panel)
	Paper.stroke(colors.wood, 5, panel)

	local padding = Instance.new("UIPadding")
	local side = UDim.new(0, Paper.PADDING)
	padding.PaddingTop, padding.PaddingBottom = side, side
	padding.PaddingLeft, padding.PaddingRight = side, side
	padding.Parent = panel

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, Paper.GAP)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = panel
	return panel
end

function Paper.text(text: string, size: number, order: number, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Font = Paper.FONT
	label.TextSize = size
	label.TextColor3 = colors.text
	label.TextWrapped = true
	label.LayoutOrder = order
	label.Text = text
	label.Parent = parent
	return label
end

-- Makes something shrink for a moment when it is pressed.
local function makePress(button: GuiObject): () -> ()
	local scale = Instance.new("UIScale")
	scale.Parent = button
	local pop = TweenService:Create(scale, PRESS, { Scale = PRESSED })
	return function()
		scale.Scale = 1
		pop:Play()
	end
end

function Paper.button(
	text: string,
	color: Color3,
	order: number,
	parent: Instance,
	onPress: () -> ()
): TextButton
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, 0, 0, 48)
	button.BackgroundColor3 = color
	button.BorderSizePixel = 0
	button.Font = Paper.FONT
	button.TextSize = 22
	button.TextColor3 = colors.onButton
	button.LayoutOrder = order
	button.Text = text
	button.Parent = parent
	Paper.round(8, button)
	Paper.stroke(color:Lerp(Color3.new(), 0.3), 2, button)
	local press = makePress(button)
	button.Activated:Connect(function()
		press()
		onPress()
	end)
	return button
end

-- The title of a panel, with a button to close it.
function Paper.header(text: string, parent: Instance, onClose: () -> ())
	local row = Instance.new("Frame")
	row.Name = "Header"
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, Paper.HEADER)
	row.LayoutOrder = 0
	row.Parent = parent
	local title = Paper.text(text, 30, 0, row)
	title.AutomaticSize = Enum.AutomaticSize.None
	title.Size = UDim2.new(1, -60, 1, 0)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local close = Paper.button("X", colors.red, 0, row, onClose)
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	close.Size = UDim2.fromOffset(52, Paper.HEADER)
end

-- Returns a function that shows or hides something. It pops open. `isScaled` also fits it to the screen, for things that
-- aren't inside something that already is.
function Paper.popup(panel: GuiObject, isScaled: boolean): (isOpen: boolean) -> ()
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local pop = Instance.new("NumberValue")
	pop.Value = 1
	local camera = Workspace.CurrentCamera

	local function update()
		local fit = if isScaled and camera then PhoneLayout.scale(camera.ViewportSize.Y) else 1
		scale.Scale = fit * pop.Value
	end
	pop.Changed:Connect(update)
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	end
	update()

	local grow = TweenService:Create(pop, OPEN, { Value = 1 })
	panel.Visible = false
	return function(isOpen)
		if isOpen == panel.Visible then
			return
		end
		grow:Cancel()
		panel.Visible = isOpen
		if isOpen then
			pop.Value = OPEN_FROM
			grow:Play()
		end
	end
end

return Paper
