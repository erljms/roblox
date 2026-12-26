--!strict
-- What's in a baul next to what the player carries, with buttons to move things.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Building"))
local Messages = require(Shared:WaitForChild("Building"):WaitForChild("Messages"))
local Resources = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local TopLabels = require(script.Parent.Parent:WaitForChild("TopLabels"))

local BaulScreen = {}

local WIDTH = 430
local LIST_HEIGHT = 240
-- The title, the buttons and the gaps.
local OTHERS_HEIGHT = 176
local BUTTON_WIDTH = 78
-- How many one press moves.
local AMOUNTS = { 1, 10, Config.baulLimit }

local state: Messages.BaulState?
local amountIndex = 2

local panel: Frame
local title: TextLabel
local list: ScrollingFrame
local amountButton: TextButton
local requestRemote: RemoteEvent

local function amountText(): string
	local amount = AMOUNTS[amountIndex]
	return if amount == Config.baulLimit then "all" else tostring(amount)
end

local function addRow(open: Messages.BaulState, item: string, order: number)
	local inside, carried = open.contents[item] or 0, open.bag[item] or 0
	local row =
		Ui.row(`{Resources.items[item].label}: {inside} inside, {carried} on you`, order, list)
	local label = row:FindFirstChildOfClass("TextLabel")
	if label then
		label.Size = UDim2.new(1, -2 * BUTTON_WIDTH - 32, 1, 0)
		label.TextSize = 16
	end
	for index, action in { "Take", "Put" } do
		local canMove = if action == "Take" then inside > 0 else carried > 0 and open.space > 0
		local button = Ui.button(
			action,
			if canMove then Ui.colors.main else Ui.colors.quiet,
			index,
			row,
			function()
				requestRemote:FireServer(action, open.model, item, AMOUNTS[amountIndex])
			end
		)
		button.Active = canMove
		button.AutoButtonColor = canMove
		button.TextSize = 16
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Size = UDim2.fromOffset(BUTTON_WIDTH, 44)
		button.Position = UDim2.new(1, -6 - (2 - index) * (BUTTON_WIDTH + 6), 0.5, 0)
	end
end

local function refresh()
	local open = state
	panel.Visible = open ~= nil
	Ui.clearRows(list)
	if open == nil then
		return
	end
	title.Text = `Baul: room for {open.space} more`
	amountButton.Text = `Move {amountText()} at a time`
	local rows = 0
	for index, item in Config.baulItems do
		if open.contents[item] or open.bag[item] then
			rows += 1
			addRow(open, item, index)
		end
	end
	if rows == 0 then
		Ui.text("It's empty, and you carry nothing that fits in it.", 17, 1, list)
	end
end

function BaulScreen.close()
	state = nil
	refresh()
end

function BaulScreen.isOpen(): boolean
	return state ~= nil
end

-- Closes when the player walks away or the baul is gone.
local function closeWhenAway()
	local open = state
	if open == nil then
		return
	end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local part = open.model:FindFirstChildWhichIsA("BasePart")
	if
		root == nil
		or part == nil
		or not root:IsA("BasePart")
		or (root.Position - part.Position).Magnitude > Config.reach
	then
		BaulScreen.close()
	end
end

function BaulScreen.start(screen: ScreenGui, onOpen: () -> ())
	requestRemote = Remotes.get("BuildRequest")

	panel = Ui.panel("Baul", WIDTH, screen)
	Ui.scale(panel)
	title = Ui.text("", 20, 1, panel)

	list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 6
	list.LayoutOrder = 2
	list.Parent = panel
	TopLabels.makeRoomFor(panel)
	Ui.placeInMiddle(panel, screen, list, OTHERS_HEIGHT, LIST_HEIGHT)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	amountButton = Ui.button("", Ui.colors.quiet, 3, panel, function()
		amountIndex = amountIndex % #AMOUNTS + 1
		refresh()
	end)
	Ui.button("Close", Ui.colors.quiet, 4, panel, BaulScreen.close)
	refresh()

	Remotes.get("BaulState").OnClientEvent:Connect(function(new: Messages.BaulState)
		-- The model can be missing if it was just destroyed.
		if new.model == nil then
			return
		end
		if new.isOpening then
			onOpen()
			state = new
			refresh()
		elseif state and state.model == new.model then
			state = new
			refresh()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			closeWhenAway()
		end
	end)
end

return BaulScreen
