--!strict
-- The building screen: a row of pieces with their costs, and buttons to turn, raise and place them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Building"))
local Costs = require(Shared:WaitForChild("Building"):WaitForChild("Costs"))
local Grid = require(Shared:WaitForChild("Building"):WaitForChild("Grid"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local Aim = require(script.Parent:WaitForChild("Aim"))
local OwnHouse = require(script.Parent:WaitForChild("OwnHouse"))
local Preview = require(script.Parent:WaitForChild("Preview"))
local MyClass = require(script.Parent.Parent:WaitForChild("Classes"):WaitForChild("MyClass"))
local TopLabels = require(script.Parent.Parent:WaitForChild("TopLabels"))

local BuildScreen = {}

local PIECE_WIDTH = 84
local PIECE_HEIGHT = 58
local SIDE_WIDTH = 150
local TOUCH_SIDE_WIDTH = 190
local BUTTON_HEIGHT = 44
-- The preview follows the player's aim this often.
local UPDATE_SECONDS = 1 / 15

local choice: Preview.Choice = { kind = "Post", turn = 0, houseTurn = 0, lift = Config.lifts[4] }
local isOpen = false
local result: Preview.Result?

local panel: Frame
local side: Frame
local message: TextLabel
local higherButton: TextButton
local turnButton: TextButton
local pieceButtons: { [string]: TextButton } = {}
local requestRemote: RemoteEvent

local function place()
	if isOpen and result and result.action then
		requestRemote:FireServer(result.action, result.value)
	end
end

local function turn()
	if OwnHouse.get() == nil then
		choice.houseTurn = (choice.houseTurn + Config.turnStep) % 360
		return
	end
	-- A roof has a fifth position: flat.
	choice.turn = (choice.turn + 1) % (if choice.kind == "Roof" then 5 else 4)
end

local function raise()
	local index = table.find(Config.lifts, choice.lift) or 1
	-- Skips the first one, 0, which is only for a floor that lies on the ground.
	choice.lift = Config.lifts[if index < #Config.lifts then index + 1 else 2]
end

local function choose(kind: string)
	choice.kind = kind :: Grid.Kind
	if kind ~= "Roof" then
		choice.turn %= 4
	end
	for name, button in pieceButtons do
		button.BackgroundColor3 = if name == kind then Ui.colors.main else Ui.colors.row
	end
end

local function refresh()
	local current = Preview.update(choice)
	result = current
	local isFirst = OwnHouse.get() == nil
	higherButton.Visible = isFirst and choice.kind == "Post"
	if Aim.usesTouch() then
		turnButton.Size = UDim2.new(
			if higherButton.Visible then 0.5 else 1,
			if higherButton.Visible then -4 else 0,
			1,
			0
		)
	end
	higherButton.Text = `Height {choice.lift}` .. (if Aim.usesTouch() then "" else " (Q)")

	local text = "Click to place. Everyone in your team can build here."
	local color = Ui.colors.text
	if Aim.usesTouch() then
		text = "Aim with the middle of the screen"
	end
	if current.problem then
		text = current.problem
		color = Color3.fromRGB(255, 150, 130)
	elseif current.isRisky then
		text = "Landslide risk: long rain can destroy a house here"
		color = Color3.fromRGB(250, 220, 110)
	end
	message.Text = text
	message.TextColor3 = color
end

function BuildScreen.open()
	if isOpen then
		return
	end
	isOpen = true
	panel.Visible = true
	side.Visible = true
	task.spawn(function()
		while isOpen do
			refresh()
			task.wait(UPDATE_SECONDS)
		end
	end)
end

function BuildScreen.close()
	isOpen = false
	result = nil
	panel.Visible = false
	side.Visible = false
	Preview.hide()
end

function BuildScreen.isOpen(): boolean
	return isOpen
end

local function buildPieceRow(parent: Instance)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, PIECE_HEIGHT)
	row.LayoutOrder = 1
	row.Parent = parent
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, 6)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row

	for index, kind in Config.kinds do
		local button = Ui.button("", Ui.colors.row, index, row, function()
			choose(kind)
		end)
		button.Size = UDim2.fromOffset(PIECE_WIDTH, PIECE_HEIGHT)
		button.TextSize = 14
		pieceButtons[kind] = button
	end
	-- A Karpintero pays less.
	MyClass.follow(function()
		local bonus = MyClass.bonus("BuildCost")
		for kind, button in pieceButtons do
			-- One material per line. The brackets drop gsub's second result.
			local cost = (string.gsub(Costs.describe(Costs.toBuild(kind, bonus)), ", ", "\n"))
			button.Text = `{Config.pieces[kind].label}\n{cost}`
		end
	end)
end

-- On a phone Turn and Height share a line, or Close would be under the jump button.
local function addTurnLine(parent: Frame): Frame
	local line = Instance.new("Frame")
	line.BackgroundTransparency = 1
	line.Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT)
	line.LayoutOrder = 2
	line.Parent = parent
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = line
	return line
end

function BuildScreen.start(screen: ScreenGui)
	requestRemote = Remotes.get("BuildRequest")
	local usesTouch = Aim.usesTouch()
	local function hint(key: string): string
		return if usesTouch then "" else ` ({key})`
	end

	panel = Ui.panel("Pieces", #Config.kinds * (PIECE_WIDTH + 6) + 18, screen)
	-- The thumbstick and jump button are at the bottom of a phone, so there it goes on top.
	panel.AnchorPoint = Vector2.new(0.5, if usesTouch then 0 else 1)
	panel.Position = if usesTouch then UDim2.new(0.5, 0, 0, 4) else UDim2.new(0.5, 0, 1, -12)
	Ui.scale(panel)
	TopLabels.makeRoomFor(panel)
	buildPieceRow(panel)
	message = Ui.text("", 16, 2, panel)

	side = Ui.panel("BuildButtons", if usesTouch then TOUCH_SIDE_WIDTH else SIDE_WIDTH, screen)
	Ui.scale(side)
	Ui.button("Place", Ui.colors.main, 1, side, place)
	local turnParent: Frame = side
	if usesTouch then
		Ui.placeAboveJump(side, screen)
		turnParent = addTurnLine(side)
	else
		side.AnchorPoint = Vector2.new(1, 0.5)
		side.Position = UDim2.new(1, -12, 0.52, 0)
	end
	turnButton = Ui.button("Turn" .. hint("R"), Ui.colors.quiet, 2, turnParent, turn)
	higherButton = Ui.button("Height", Ui.colors.quiet, 3, turnParent, raise)
	local closeButton = Ui.button("Close" .. hint("B"), Ui.colors.quiet, 4, side, BuildScreen.close)
	for _, button in { turnButton, higherButton, closeButton } do
		button.Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT)
	end
	if usesTouch then
		turnButton.TextSize = 15
		higherButton.TextSize = 15
		higherButton.Size = UDim2.new(0.5, -4, 1, 0)
	end

	choose("Post")
	BuildScreen.close()

	UserInputService.InputBegan:Connect(function(input, wasUsed)
		if wasUsed or not isOpen then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			place()
		elseif input.KeyCode == Enum.KeyCode.R then
			turn()
		elseif input.KeyCode == Enum.KeyCode.Q then
			raise()
		end
	end)
end

return BuildScreen
