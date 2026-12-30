--!strict
-- What the merchant sells, with a button to buy each thing. The server decides; this only shows and asks.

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
local TopLabels = require(script.Parent.Parent:WaitForChild("TopLabels"))

local StoreScreen = {}

local WIDTH = 440
local ROW_HEIGHT = 60
local ROW_GAP = 6
-- More goods than this scroll.
local MOST_ROWS = 4
local BUTTON_WIDTH = 78
-- The title, your money, a message, Close and the gaps.
local OTHERS_HEIGHT = 176
local MESSAGE_SECONDS = 3
-- Keeps the place of the message, so the panel and its buttons don't move when one comes.
local NO_MESSAGE = " "

-- Where the store is while the panel is open.
local place: Vector3? = nil
local latest = 0

local panel: Frame
local balance: TextLabel
local message: TextLabel
local list: ScrollingFrame
local remote: RemoteEvent

local function isSelling(): boolean
	return Workspace:GetAttribute(Messages.isSelling) == true
end

local function addGood(good: Config.Good, order: number)
	local item = Resources.items[good.item]
	local problem = Store.problem(good, {
		canAct = true,
		isOpen = isSelling(),
		isNear = true,
		hasOne = item.onlyOne ~= nil and BagData.count(good.item) > 0,
		balance = Balance.get(),
	})
	local name = if good.amount > 1 then `{good.amount} {item.label}` else item.label
	local row = Ui.row(`{name}: {Payouts.peso(good.price)}\n{good.text}`, order, list)
	row.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
	local label = row:FindFirstChildOfClass("TextLabel")
	if label then
		label.Size = UDim2.new(1, -BUTTON_WIDTH - 26, 1, 0)
		label.TextSize = 16
	end
	-- It can still be pressed, because then the server says what is wrong.
	local color = if problem then Ui.colors.quiet else Ui.colors.main
	local button = Ui.button("Buy", color, 1, row, function()
		remote:FireServer("Buy", good.id)
	end)
	button.TextSize = 16
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Size = UDim2.fromOffset(BUTTON_WIDTH, 48)
	button.Position = UDim2.new(1, -6, 0.5, 0)
end

local function refresh()
	if place == nil then
		return
	end
	balance.Text = if isSelling()
		then `You have {Payouts.peso(Balance.get())}`
		else "The merchant is away"
	Ui.clearRows(list)
	for order, good in Config.goods do
		addGood(good, order)
	end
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
	Ui.placeInMiddle(panel, screen, list, OTHERS_HEIGHT, rows * (ROW_HEIGHT + ROW_GAP))
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, ROW_GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	message = Ui.text(NO_MESSAGE, 17, 4, panel)
	Ui.button("Close", Ui.colors.quiet, 5, panel, StoreScreen.close)

	Balance.follow(refresh)
	BagData.changed:connect(refresh)
	Workspace:GetAttributeChangedSignal(Messages.isSelling):Connect(refresh)
	Remotes.get(Messages.opened).OnClientEvent:Connect(function(at: Vector3)
		onOpen()
		open(at)
	end)
end

return StoreScreen
