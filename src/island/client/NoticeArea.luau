--!strict
-- The place for short messages, under the day and the money. It is above every panel, and messages that come at
-- the same time stand below each other instead of covering one another.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ui = require(Shared:WaitForChild("Ui"))

local TopLabels = require(script.Parent:WaitForChild("TopLabels"))

local NoticeArea = {}

-- Above the panels, and below the card at the end of the match.
local DISPLAY_ORDER = 1
-- The day and the money, with a gap. They shrink with the screen, so this always has room for them.
local LABELS_HEIGHT = 36
local GAP = 6
-- Low boxes, so two messages fit above the open bag.
local EDGE = 6
local TEXT_SIZE = 16
local TEXT_WIDTH = 420

local area: Frame?

local function make(): Frame
	local screen = Ui.screen("Notices", Players.LocalPlayer:WaitForChild("PlayerGui"))
	screen.DisplayOrder = DISPLAY_ORDER
	local made = Instance.new("Frame")
	made.Name = "Area"
	made.BackgroundTransparency = 1
	made.AnchorPoint = Vector2.new(0.5, 0)
	made.Position = UDim2.new(0.5, 0, 0, TopLabels.TOP + LABELS_HEIGHT)
	made.AutomaticSize = Enum.AutomaticSize.XY
	made.Parent = screen
	-- Once for all boxes, so the list knows how high each of them is.
	Ui.scale(made)

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, GAP)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = made
	area = made
	return made
end

-- A hidden box for messages. Lower orders are higher on the screen. Don't scale it: the area does that.
function NoticeArea.add(name: string, width: number, order: number): Frame
	local box = Ui.panel(name, width, area or make())
	local padding = box:FindFirstChildOfClass("UIPadding")
	if padding then
		padding.PaddingTop = UDim.new(0, EDGE)
		padding.PaddingBottom = UDim.new(0, EDGE)
	end
	box.LayoutOrder = order
	box.Visible = false
	return box
end

-- Returns a function that shows a line of text for some seconds. A new text replaces the one before it.
function NoticeArea.addText(name: string, order: number): (text: string, seconds: number) -> ()
	local box = NoticeArea.add(name, TEXT_WIDTH, order)
	local label = Ui.text("", TEXT_SIZE, 1, box)
	local latest = 0
	return function(text, seconds)
		latest += 1
		local mine = latest
		label.Text = text
		box.Visible = true
		task.delay(seconds, function()
			if latest == mine then
				box.Visible = false
			end
		end)
	end
end

return NoticeArea
