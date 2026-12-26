--!strict
-- The bag and the crafting list, in one panel with two tabs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local Crafting = require(Shared:WaitForChild("Resources"):WaitForChild("Crafting"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local BagData = require(script.Parent:WaitForChild("BagData"))
local TopLabels = require(script.Parent.Parent:WaitForChild("TopLabels"))

local BagScreen = {}

local WIDTH = 440
local LIST_HEIGHT = 250
-- The title, the tabs, the buttons and the gaps.
local OTHERS_HEIGHT = 160
local BUTTON_WIDTH = 78
local UPDATE_SECONDS = 0.5
local AMOUNTS = { 1, 5, Config.mostAtOnce }
local USE_LABELS = {
	Eat = "Eat",
	Heal = "Heal",
	PlaceFire = "Place",
	LightTorch = "Light",
	Splash = "Splash",
	Signal = "Use",
}

local tab: "Bag" | "Craft" = "Bag"
local amountIndex = 1
local wasNearFire = false

local panel: Frame
local title: TextLabel
local list: ScrollingFrame
local bagTab: TextButton
local craftTab: TextButton
local amountButton: TextButton
local remote: RemoteEvent

local function smallButton(text: string, color: Color3, place: number, row: Frame, press: () -> ())
	local button = Ui.button(text, color, place, row, press)
	button.TextSize = 16
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Size = UDim2.fromOffset(BUTTON_WIDTH, 44)
	button.Position = UDim2.new(1, -6 - place * (BUTTON_WIDTH + 6), 0.5, 0)
end

local function setLabel(row: Frame, buttons: number)
	local label = row:FindFirstChildOfClass("TextLabel")
	if label then
		label.Size = UDim2.new(1, -buttons * (BUTTON_WIDTH + 6) - 20, 1, 0)
		label.TextSize = 16
	end
end

local function addItem(item: string, amount: number, order: number)
	local rule = Config.items[item]
	local isTool = rule.group ~= "Carried"
	local row =
		Ui.row(if isTool and amount == 1 then rule.label else `{rule.label}: {amount}`, order, list)
	setLabel(row, 2)
	if not isTool then
		smallButton("Throw", Ui.colors.warning, 0, row, function()
			local most = math.min(AMOUNTS[amountIndex], BagData.count(item))
			if most > 0 then
				remote:FireServer("ThrowAway", item, most)
			end
		end)
	end
	local use = rule.use
	if use then
		smallButton(USE_LABELS[use], Ui.colors.main, if isTool then 0 else 1, row, function()
			remote:FireServer("Use", item)
		end)
	end
end

local function addRecipe(recipe: Config.Recipe, order: number)
	local rule = Config.items[recipe.item]
	-- One is enough of a tool, whatever amount is chosen.
	local times = if rule.onlyOne then 1 else AMOUNTS[amountIndex]
	local cost: { [string]: number } = {}
	for item, amount in recipe.cost do
		cost[item] = amount * times
	end
	local made = recipe.amount * times
	local name = if made > 1 then `{rule.label} x{made}` else rule.label
	local place = if recipe.needsFire then ", at a siga" else ""
	local row = Ui.row(`{name}\n{Crafting.describe(cost)}{place}`, order, list)
	setLabel(row, 1)

	local problem = Crafting.problem(recipe, times, BagData.count, BagData.get().space, wasNearFire)
	-- It can still be pressed, because then the server says what is missing.
	smallButton("Make", if problem then Ui.colors.quiet else Ui.colors.main, 0, row, function()
		remote:FireServer("Craft", recipe.id, times)
	end)
end

local function refresh()
	if not panel.Visible then
		return
	end
	wasNearFire = BagData.isNearFire()
	local scrolled = list.CanvasPosition
	Ui.clearRows(list)
	local bag = BagData.get()
	title.Text = `Bag: {bag.limit - bag.space} of {bag.limit}`
	bagTab.BackgroundColor3 = if tab == "Bag" then Ui.colors.main else Ui.colors.quiet
	craftTab.BackgroundColor3 = if tab == "Craft" then Ui.colors.main else Ui.colors.quiet
	amountButton.Text =
		`{if tab == "Bag" then "Throw away" else "Make"} {AMOUNTS[amountIndex]} at a time`
	if tab == "Bag" then
		for order, item in Config.itemOrder do
			local amount = BagData.count(item)
			if amount > 0 then
				addItem(item, amount, order)
			end
		end
	else
		for order, recipe in Config.recipes do
			addRecipe(recipe, order)
		end
	end
	list.CanvasPosition = scrolled
end

function BagScreen.isOpen(): boolean
	return panel.Visible
end

function BagScreen.close()
	panel.Visible = false
end

function BagScreen.open()
	panel.Visible = true
	refresh()
end

local function addTabs()
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 44)
	row.LayoutOrder = 2
	row.Parent = panel
	local function add(name: "Bag" | "Craft", position: number): TextButton
		local button = Ui.button(name, Ui.colors.quiet, 1, row, function()
			tab = name
			list.CanvasPosition = Vector2.zero
			refresh()
		end)
		button.Size = UDim2.new(0.5, -4, 1, 0)
		button.Position = UDim2.new(position, if position > 0 then 4 else 0, 0, 0)
		return button
	end
	bagTab = add("Bag", 0)
	craftTab = add("Craft", 0.5)
end

-- `isOtherOpen` says when another screen opened on top.
function BagScreen.start(screen: ScreenGui, isOtherOpen: () -> boolean)
	remote = Remotes.get("BagRequest")
	panel = Ui.panel("Bag", WIDTH, screen)
	panel.Visible = false
	Ui.scale(panel)
	title = Ui.text("", 20, 1, panel)

	list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 6
	list.LayoutOrder = 3
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	addTabs()
	TopLabels.makeRoomFor(panel)
	Ui.placeInMiddle(panel, screen, list, OTHERS_HEIGHT, LIST_HEIGHT)

	-- Side by side, so the panel still fits on a small phone.
	local bottom = Instance.new("Frame")
	bottom.BackgroundTransparency = 1
	bottom.Size = UDim2.new(1, 0, 0, 44)
	bottom.LayoutOrder = 4
	bottom.Parent = panel
	amountButton = Ui.button("", Ui.colors.quiet, 1, bottom, function()
		amountIndex = amountIndex % #AMOUNTS + 1
		refresh()
	end)
	amountButton.TextSize = 16
	amountButton.Size = UDim2.new(0.65, -4, 1, 0)
	local closeButton = Ui.button("Close", Ui.colors.quiet, 2, bottom, BagScreen.close)
	closeButton.TextSize = 16
	closeButton.Size = UDim2.new(0.35, -4, 1, 0)
	closeButton.Position = UDim2.new(0.65, 4, 0, 0)

	BagData.changed:connect(refresh)
	task.spawn(function()
		while true do
			task.wait(UPDATE_SECONDS)
			if panel.Visible then
				if isOtherOpen() then
					BagScreen.close()
				elseif BagData.isNearFire() ~= wasNearFire then
					refresh()
				end
			end
		end
	end)
end

return BagScreen
