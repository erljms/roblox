--!strict
-- What the merchant sells and buys, with a button for each thing. The server decides; this only shows and asks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Money"))
local Messages = require(Shared:WaitForChild("Money"):WaitForChild("Messages"))
local Payouts = require(Shared:WaitForChild("Money"):WaitForChild("Payouts"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Resources = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local Store = require(Shared:WaitForChild("Money"):WaitForChild("Store"))
local Ui = require(Shared:WaitForChild("Ui"))

local BagData = require(script.Parent.Parent:WaitForChild("Inventory"):WaitForChild("BagData"))
local Balance = require(script.Parent:WaitForChild("Balance"))
local FishRows = require(script.Parent:WaitForChild("FishRows"))
local StoreRow = require(script.Parent:WaitForChild("StoreRow"))
local TopLabels = require(script.Parent.Parent:WaitForChild("TopLabels"))

local StoreScreen = {}

local WIDTH = 440
local ROW_GAP = 6
-- More goods than this scroll.
local MOST_ROWS = 4
-- The title, your money, a message, the buttons at the bottom and the gaps.
local OTHERS_HEIGHT = 176
local MESSAGE_SECONDS = 3
-- Keeps the place of the message, so the panel and its buttons don't move when one comes.
local NO_MESSAGE = " "

-- Where the store is while the panel is open.
local place: Vector3? = nil
local latest = 0
-- Which of the two lists shows.
local isSellingFish = false

local panel: Frame
local balance: TextLabel
local message: TextLabel
local list: ScrollingFrame
local switchButton: TextButton
local remote: RemoteEvent

local function isSelling(): boolean
	return Workspace:GetAttribute(Messages.isSelling) == true
end

local function discount(): number
	local value = Players.LocalPlayer:GetAttribute(Messages.discount)
	return if type(value) == "number" then value else 0
end

local function send(action: string, value: any)
	remote:FireServer(action, value)
end

local function addGood(good: Config.Good, order: number)
	local item = Resources.items[good.item]
	local problem = Store.problem(good, {
		canAct = true,
		isOpen = isSelling(),
		isNear = true,
		hasOne = item.onlyOne ~= nil and BagData.count(good.item) > 0,
		balance = Balance.get(),
		discount = discount(),
	})
	local name = if good.amount > 1 then `{good.amount} {item.label}` else item.label
	local price = Payouts.peso(Store.price(good, discount()))
	StoreRow.add(list, order, `{name}: {price}\n{good.text}`, {
		{
			text = "Buy",
			isReady = problem == nil,
			press = function()
				send("Buy", good.id)
			end,
		},
	})
end

local function header(): string
	local money = `You have {Payouts.peso(Balance.get())}`
	if not isSelling() then
		return "The merchant is away"
	elseif isSellingFish then
		return `{money}. Fish limit left: {Payouts.peso(FishRows.left())}`
	elseif discount() > 0 then
		return `{money}. Today {math.round(discount() * 100)}% off for you`
	end
	return money
end

local function refresh()
	if place == nil then
		return
	end
	balance.Text = header()
	switchButton.Text = if isSellingFish then "Buy things" else "Sell fish"
	Ui.clearRows(list)
	if isSellingFish then
		FishRows.show(list, send)
		return
	end
	for order, good in Config.goods do
		addGood(good, order)
	end
end

local function switch()
	isSellingFish = not isSellingFish
	list.CanvasPosition = Vector2.zero
	refresh()
end

function StoreScreen.isOpen(): boolean
	return place ~= nil
end

function StoreScreen.close()
	place = nil
	panel.Visible = false
end

local function open(at: Vector3)
	place = at
	isSellingFish = false
	message.Text = NO_MESSAGE
	list.CanvasPosition = Vector2.zero
	panel.Visible = true
	refresh()
end

-- Also when the player's character is gone.
function StoreScreen.isTooFar(): boolean
	local at, position = place, BagData.position()
	return at ~= nil
		and (
			position == nil
			or (position - at).Magnitude > Config.store.reach + Config.store.reachSlack
		)
end

-- A line in the panel, such as what you bought.
function StoreScreen.say(text: string)
	latest += 1
	local mine = latest
	message.Text = text
	task.wait(MESSAGE_SECONDS)
	if latest == mine then
		message.Text = NO_MESSAGE
	end
end

-- `onOpen` closes the other screens.
function StoreScreen.start(screen: ScreenGui, onOpen: () -> ())
	remote = Remotes.get(Messages.request)

	panel = Ui.panel("Store", WIDTH, screen)
	panel.Visible = false
	Ui.scale(panel)
	Ui.text("Sari-sari store", 22, 1, panel)
	balance = Ui.text("", 18, 2, panel)

	list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	local rows = math.min(#Config.goods, MOST_ROWS)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 6
	list.LayoutOrder = 3
	list.Parent = panel
	TopLabels.makeRoomFor(panel)
	Ui.placeInMiddle(panel, screen, list, OTHERS_HEIGHT, rows * (StoreRow.HEIGHT + ROW_GAP))
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, ROW_GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	message = Ui.text(NO_MESSAGE, 17, 4, panel)
	-- These two share a line, or the list would be too short on a phone.
	local lastLine = Instance.new("Frame")
	lastLine.BackgroundTransparency = 1
	lastLine.Size = UDim2.new(1, 0, 0, 52)
	lastLine.LayoutOrder = 5
	lastLine.Parent = panel
	switchButton = Ui.button("", Ui.colors.main, 1, lastLine, switch)
	switchButton.Size = UDim2.new(0.5, -4, 1, 0)
	local closeButton = Ui.button("Close", Ui.colors.quiet, 2, lastLine, StoreScreen.close)
	closeButton.Size = UDim2.new(0.5, -4, 1, 0)
	closeButton.Position = UDim2.new(0.5, 4, 0, 0)

	Balance.follow(refresh)
	FishRows.follow(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal(Messages.discount):Connect(refresh)
	BagData.changed:connect(refresh)
	Workspace:GetAttributeChangedSignal(Messages.isSelling):Connect(refresh)
	Remotes.get(Messages.opened).OnClientEvent:Connect(function(at: Vector3)
		onOpen()
		open(at)
	end)
end

return StoreScreen
