--!strict
-- The bars for health, hunger, warmth and air, the lives, and why you are losing health.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local Bars = {}

type Bar = { attribute: string, name: string, color: Color3, hidesWhenFull: boolean }

local BARS: { Bar } = {
	{
		attribute = "Health",
		name = "Health",
		color = Color3.fromRGB(200, 70, 70),
		hidesWhenFull = false,
	},
	{
		attribute = "Hunger",
		name = "Hunger",
		color = Color3.fromRGB(200, 140, 50),
		hidesWhenFull = false,
	},
	{
		attribute = "Warmth",
		name = "Warmth",
		color = Color3.fromRGB(215, 105, 45),
		hidesWhenFull = true,
	},
	{
		attribute = "Air",
		name = "Air",
		color = Color3.fromRGB(60, 140, 200),
		hidesWhenFull = true,
	},
}
local REASONS: { [string]: string } = {
	Drowning = "You're drowning! Get your head above the water",
	Wind = "The wind is hurting you! Get indoors",
	Cold = "You're freezing! Get out of the water, or to a siga",
	Hunger = "You're starving! Eat something",
	Fall = "You fell",
	Collapse = "A piece of a house fell on you",
	Landslide = "The landslide hit you",
}
local FULL = 100
-- Below this the bar's name turns red.
local LOW = 25
local BAR_WIDTH = 118
local BAR_HEIGHT = 24
local NOTICE_SECONDS = 3

local player = Players.LocalPlayer

local function follow(attribute: string, update: () -> ())
	player:GetAttributeChangedSignal(attribute):Connect(update)
	update()
end

local function round(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = parent
end

local function addBar(bar: Bar, order: number, row: Frame)
	local back = Instance.new("Frame")
	back.Name = bar.name
	back.Size = UDim2.fromOffset(BAR_WIDTH, BAR_HEIGHT)
	back.BackgroundColor3 = Ui.colors.row
	back.BorderSizePixel = 0
	back.LayoutOrder = order
	back.Parent = row
	round(back)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = bar.color
	fill.BorderSizePixel = 0
	fill.Parent = back
	round(fill)

	local label = Ui.text("", 14, 1, back)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.fromScale(1, 1)
	label.ZIndex = 2

	follow(bar.attribute, function()
		local value = player:GetAttribute(bar.attribute)
		local amount = if type(value) == "number" then value else FULL
		fill.Size = UDim2.fromScale(amount / FULL, 1)
		label.Text = `{bar.name} {amount}`
		label.TextColor3 = if amount <= LOW then Color3.fromRGB(255, 150, 140) else Ui.colors.text
		back.Visible = not (bar.hidesWhenFull and amount >= FULL)
	end)
end

local function addRow(screen: ScreenGui): Frame
	-- The computer has room at the side. On a phone the joystick and the jump button leave the middle free.
	local isPhone = DeviceSpeed.isPhone()
	local side = if isPhone then 0.5 else 0
	local row = Instance.new("Frame")
	row.Name = "Bars"
	row.AnchorPoint = Vector2.new(side, 1)
	row.Position = UDim2.new(side, if isPhone then 0 else 12, 1, -10)
	row.AutomaticSize = Enum.AutomaticSize.XY
	row.BackgroundColor3 = Ui.colors.panel
	row.BackgroundTransparency = 0.25
	row.BorderSizePixel = 0
	row.Parent = screen
	round(row)
	Ui.scale(row)

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = row

	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 6)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row
	return row
end

local function addMessage(screen: ScreenGui): (string) -> ()
	local box = Ui.panel("Message", 460, screen)
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Position = UDim2.new(0.5, 0, 1, -72)
	box.Visible = false
	Ui.scale(box)
	local label = Ui.text("", 18, 1, box)
	return function(text)
		label.Text = text
		box.Visible = text ~= ""
	end
end

function Bars.start(screen: ScreenGui)
	local row = addRow(screen)
	for index, bar in BARS do
		addBar(bar, index, row)
	end
	local lives = Ui.text("", 16, #BARS + 1, row)
	lives.Size = UDim2.fromOffset(62, BAR_HEIGHT)
	lives.AutomaticSize = Enum.AutomaticSize.None
	lives.TextWrapped = false
	follow("Lives", function()
		local amount = player:GetAttribute("Lives") or 0
		lives.Text = if amount == 1 then "1 life" else `{amount} lives`
	end)
	follow("LifeState", function()
		row.Visible = player:GetAttribute("LifeState") == "Alive"
	end)

	local setMessage = addMessage(screen)
	-- A notice from the server covers the reason for a moment.
	local notice = ""
	local latest = 0
	local function update()
		local isAlive = player:GetAttribute("LifeState") == "Alive"
		local reason = REASONS[(player:GetAttribute("HurtBy") or "") :: string]
		setMessage(if notice ~= "" then notice elseif isAlive and reason then reason else "")
	end
	follow("HurtBy", update)
	follow("LifeState", update)
	Remotes.get("SurvivalNotice").OnClientEvent:Connect(function(text: string)
		latest += 1
		local mine = latest
		notice = text
		update()
		task.wait(NOTICE_SECONDS)
		if latest == mine then
			notice = ""
			update()
		end
	end)
end

return Bars
