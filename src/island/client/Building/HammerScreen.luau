--!strict
-- The martilyo screen: pick a piece of your house to see its health, repair it, upgrade it, put a brace on it or
-- take it down. Pieces of other houses can only be repaired.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Building"))
local Brace = require(Shared:WaitForChild("Building"):WaitForChild("Brace"))
local Costs = require(Shared:WaitForChild("Building"):WaitForChild("Costs"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local Aim = require(script.Parent:WaitForChild("Aim"))
local MyClass = require(script.Parent.Parent:WaitForChild("Classes"):WaitForChild("MyClass"))
local OwnHouse = require(script.Parent:WaitForChild("OwnHouse"))

local HammerScreen = {}

local WIDTH = 230
-- Low enough for all buttons to fit above the jump button on a small phone.
local TOUCH_HEIGHT = 44
local BUTTON_HEIGHT = 52
local UPDATE_SECONDS = 0.2
-- The server decides how fast hits count. This only has to be faster.
local REPAIR_EVERY = 0.25

local isOpen = false
local isRepairing = false
local target: Model?
-- How many pieces the target holds up, and the target and house that was counted for.
local falling = 0
local countedTarget: Model?
local countedHouse: OwnHouse.OwnHouse?

local screenGui: ScreenGui
local panel: Frame
local title: TextLabel
local health: TextLabel
local repairButton: TextButton
local upgradeButton: TextButton
local braceButton: TextButton
local takeDownButton: TextButton
local lastLine: Frame
-- What the panel is laid out for. Nil until the first time.
local isTouchLayout: boolean?
local highlight: Highlight
local requestRemote: RemoteEvent

local function send(action: string)
	if target then
		requestRemote:FireServer(action, target)
	end
end

-- Runs again when it changes, because Roblox can learn only later that a screen is touched.
local function arrange(isTouch: boolean)
	isTouchLayout = isTouch
	Ui.placeAtRight(panel, screenGui, isTouch, 0.42)
	title.TextSize = if isTouch then 18 else 20
	for _, part in { repairButton, upgradeButton, braceButton, lastLine } :: { GuiObject } do
		part.Size = UDim2.new(1, 0, 0, if isTouch then TOUCH_HEIGHT else BUTTON_HEIGHT)
	end
end

local function refresh()
	local isTouch = Aim.usesTouch()
	if isTouch ~= isTouchLayout then
		arrange(isTouch)
	end
	if target and target.Parent == nil then
		target = nil
	end
	highlight.Adornee = target
	highlight.Enabled = target ~= nil
	local piece = target
	repairButton.Visible = piece ~= nil
	upgradeButton.Visible = piece ~= nil
	braceButton.Visible = piece ~= nil
	takeDownButton.Visible = piece ~= nil
	if piece == nil then
		isRepairing = false
		title.Text = "Martilyo"
		health.Text = if isTouch then "Tap a piece of a house" else "Click a piece of a house"
		return
	end

	local kind = piece:GetAttribute("Kind") :: string
	local material = piece:GetAttribute("Material") :: string
	local now = piece:GetAttribute("Health") :: number
	local max = piece:GetAttribute("MaxHealth") :: number
	local isBraced = piece:GetAttribute("Braced") == true
	local rule = Config.materials[material]
	local isOwn = OwnHouse.owns(piece)
	title.Text = if kind == "Baul" then rule.label else `{Config.pieces[kind].label}: {rule.label}`
	health.Text = `Health {now} of {max}`
		.. (if piece:GetAttribute("Wet") then ", wet" else "")
		.. (if isBraced then ", with a brace" else "")
		.. (if isOwn then "" else "\nNot your house: you can only repair it")

	repairButton.Text = `Hold to repair\n{Costs.describe(rule.repair)} a hit`
	repairButton.Visible = now < max
	takeDownButton.Visible = isOwn
	local upgrade = rule.upgrade
	upgradeButton.Visible = isOwn and upgrade ~= nil
	local cost = Costs.toUpgrade(material, MyClass.bonus("BuildCost"))
	if upgrade and cost then
		local label = Config.materials[upgrade.next].label
		upgradeButton.Text = `{label}\n{Costs.describe(cost)}`
	end

	braceButton.Visible = isOwn and kind ~= "Baul" and not isBraced
	local problem = Brace.problem(material, isBraced)
	braceButton.Text = if problem
		then `Brace\n{problem}`
		else `Stronger against wind\n{Costs.describe(Config.brace.cost)}`
	braceButton.BackgroundTransparency = if problem then 0.5 else 0

	local house = OwnHouse.get()
	if countedTarget ~= piece or countedHouse ~= house then
		countedTarget = piece
		countedHouse = house
		falling = OwnHouse.countFalling(piece)
	end
	takeDownButton.Text = if falling > 0 then `Take down\n{falling} more fall!` else "Take down"
end

local function pick(at: Vector2)
	local instance = Aim.instanceAt(at)
	local model = instance and instance:FindFirstAncestorOfClass("Model")
	if model and model:GetAttribute("Kind") and model:GetAttribute("HouseId") then
		target = model
	else
		target = nil
	end
	isRepairing = false
	refresh()
end

local function startRepairing()
	if isRepairing then
		return
	end
	isRepairing = true
	task.spawn(function()
		while isRepairing and isOpen do
			local piece = target
			if piece == nil then
				break
			end
			local now = piece:GetAttribute("Health") :: number
			local max = piece:GetAttribute("MaxHealth") :: number
			if now >= max then
				break
			end
			send("Repair")
			task.wait(REPAIR_EVERY)
		end
		isRepairing = false
	end)
end

-- Called when the server refuses something, such as when the kahoy runs out.
function HammerScreen.stopRepairing()
	isRepairing = false
end

function HammerScreen.open()
	if isOpen then
		return
	end
	isOpen = true
	panel.Visible = true
	task.spawn(function()
		while isOpen do
			refresh()
			task.wait(UPDATE_SECONDS)
		end
	end)
end

function HammerScreen.close()
	isOpen = false
	isRepairing = false
	target = nil
	panel.Visible = false
	highlight.Adornee = nil
	highlight.Enabled = false
end

function HammerScreen.isOpen(): boolean
	return isOpen
end

function HammerScreen.start(screen: ScreenGui)
	requestRemote = Remotes.get("BuildRequest")

	panel = Ui.panel("Hammer", WIDTH, screen)
	screenGui = screen
	Ui.scale(panel)
	title = Ui.text("", 20, 1, panel)
	health = Ui.text("", 16, 2, panel)
	repairButton = Ui.button("", Ui.colors.main, 3, panel, function() end)
	upgradeButton = Ui.button("", Ui.colors.quiet, 4, panel, function()
		send("Upgrade")
	end)
	braceButton = Ui.button("", Ui.colors.quiet, 5, panel, function()
		send("Brace")
	end)
	-- These two share a line, or the panel wouldn't fit on a phone.
	lastLine = Instance.new("Frame")
	lastLine.BackgroundTransparency = 1
	lastLine.LayoutOrder = 6
	lastLine.Parent = panel
	takeDownButton = Ui.button("", Ui.colors.warning, 1, lastLine, function()
		send("TakeDown")
	end)
	takeDownButton.Size = UDim2.new(0.6, -4, 1, 0)
	local closeButton = Ui.button("Close", Ui.colors.quiet, 2, lastLine, HammerScreen.close)
	closeButton.Size = UDim2.new(0.4, -4, 1, 0)
	closeButton.Position = UDim2.fromScale(0.6, 0) + UDim2.fromOffset(4, 0)
	closeButton.TextSize = 16
	for _, button in { repairButton, upgradeButton, braceButton, takeDownButton } do
		button.TextSize = 16
	end
	arrange(Aim.usesTouch())
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		arrange(Aim.usesTouch())
	end)

	highlight = Instance.new("Highlight")
	highlight.FillTransparency = 0.7
	highlight.FillColor = Ui.colors.main
	-- Without a target it would light up its parent, so it's switched off then.
	highlight.Enabled = false
	highlight.Parent = Workspace

	repairButton.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			startRepairing()
		end
	end)
	-- Anywhere on the screen, because the finger or mouse may slide off the button first.
	UserInputService.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			isRepairing = false
		end
	end)

	UserInputService.InputBegan:Connect(function(input, wasUsed)
		if isOpen and not wasUsed and input.UserInputType == Enum.UserInputType.MouseButton1 then
			pick(UserInputService:GetMouseLocation())
		end
	end)
	-- A tap, not any touch: dragging to look around must not change the choice.
	UserInputService.TouchTapInWorld:Connect(function(at, wasUsed)
		if isOpen and not wasUsed then
			pick(at)
		end
	end)
	HammerScreen.close()
end

return HammerScreen
