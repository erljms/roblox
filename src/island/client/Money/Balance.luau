--!strict
-- How much money you have, next to the day at the top of the screen, and short messages about it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Messages = require(Shared:WaitForChild("Money"):WaitForChild("Messages"))
local Payouts = require(Shared:WaitForChild("Money"):WaitForChild("Payouts"))
local Ui = require(Shared:WaitForChild("Ui"))

local TopLabels = require(script.Parent.Parent:WaitForChild("TopLabels"))

local Balance = {}

local MONEY_COLOR = Color3.fromRGB(255, 215, 106)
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

local function addLabel()
	local label = TopLabels.addText(2)
	label.TextColor3 = MONEY_COLOR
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
	addLabel()
	return addNotice(screen)
end

return Balance
