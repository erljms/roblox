--!strict
-- How much money you have, next to the day at the top of the screen, and short messages about it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Messages = require(Shared:WaitForChild("Money"):WaitForChild("Messages"))
local Payouts = require(Shared:WaitForChild("Money"):WaitForChild("Payouts"))

local NoticeArea = require(script.Parent.Parent:WaitForChild("NoticeArea"))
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
function Balance.start(): (text: string) -> ()
	addLabel()
	local show = NoticeArea.addText("MoneyNotice", 5)
	return function(text)
		show(text, NOTICE_SECONDS)
	end
end

return Balance
