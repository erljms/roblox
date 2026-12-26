--!strict
-- How much money you have, next to the day at the top of the screen, and short messages about it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local Messages = require(Shared:WaitForChild("Money"):WaitForChild("Messages"))
local Payouts = require(Shared:WaitForChild("Money"):WaitForChild("Payouts"))
local Ui = require(Shared:WaitForChild("Ui"))

local Balance = {}

-- The same as the day, which is in the middle and 120 wide.
local TOP = if Debug.enabled and RunService:IsStudio() then 84 else 8
local HEIGHT = 28
local FROM_MIDDLE = 68
local WIDTH = 90
local NOTICE_SECONDS = 5

local player = Players.LocalPlayer

function Balance.get(): number
	local value = player:GetAttribute(Messages.balance)
	return if type(value) == "number" then value else 0
end

-- Calls `update` now and after every change.
function Balance.follow(update: () -> ())
	player:GetAttributeChangedSignal(Messages.balance):Connect(update)
	update()
end

local function addLabel(screen: ScreenGui)
	-- Scaled around the middle, so the money stays beside the day on every screen.
	local middle = Instance.new("Frame")
	middle.Name = "Money"
	middle.BackgroundTransparency = 1
	middle.AnchorPoint = Vector2.new(0.5, 0)
	middle.Position = UDim2.new(0.5, 0, 0, TOP)
	middle.Size = UDim2.fromOffset(2 * (FROM_MIDDLE + WIDTH), HEIGHT)
	middle.Parent = screen
	Ui.scale(middle)

	local label = Ui.text("", 18, 1, middle)
	label.AnchorPoint = Vector2.new(1, 0)
	label.Position = UDim2.fromScale(1, 0)
	label.Size = UDim2.fromOffset(WIDTH, HEIGHT)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.BackgroundColor3 = Ui.colors.panel
	label.BackgroundTransparency = 0.25
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	Balance.follow(function()
		label.Text = Payouts.peso(Balance.get())
	end)
end

-- Returns a function that shows a message for a moment.
local function addNotice(screen: ScreenGui): (text: string) -> ()
	local box = Ui.panel("MoneyNotice", 420, screen)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	-- Below the weather's messages, because both come when a typhoon ends.
	box.Position = UDim2.fromScale(0.5, 0.45)
	box.Visible = false
	Ui.scale(box)
	local label = Ui.text("", 20, 1, box)

	local latest = 0
	return function(text)
		latest += 1
		local mine = latest
		label.Text = text
		box.Visible = true
		task.wait(NOTICE_SECONDS)
		if latest == mine then
			box.Visible = false
		end
	end
end

function Balance.start(screen: ScreenGui): (text: string) -> ()
	addLabel(screen)
	return addNotice(screen)
end

return Balance
