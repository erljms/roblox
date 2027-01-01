--!strict
-- The panel to buy and choose a class, with a paper card for each one. The server decides; this only shows and asks.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Classes = require(Shared:WaitForChild("Config"):WaitForChild("Classes"))
local LobbyState = require(Shared:WaitForChild("LobbyState"))
local Payouts = require(Shared:WaitForChild("Money"):WaitForChild("Payouts"))
local PhoneLayout = require(Shared:WaitForChild("PhoneLayout"))
local Ui = require(Shared:WaitForChild("Ui"))
local ClassPictures = require(script.Parent:WaitForChild("ClassPictures"))
local LobbyLayout = require(script.Parent:WaitForChild("LobbyLayout"))
local Paper = require(script.Parent:WaitForChild("Paper"))

export type Send = (action: LobbyState.LobbyAction, target: (number | string)?) -> ()
export type ClassPanel = {
	update: (state: LobbyState.LobbyState) -> (),
	setOpen: (isOpen: boolean) -> (),
}

local MONEY_HEIGHT = 22
local BUTTON_HEIGHT = 48
local SCROLL_BAR = 6
-- Everything in the panel around the cards.
local AROUND_X = 2 * Paper.PADDING
local AROUND_Y = Paper.HEADER + MONEY_HEIGHT + 2 * Paper.GAP + 2 * Paper.PADDING + SCROLL_BAR
-- A class costs whole matches of money, so buying takes a second tap within this time.
local SURE_SECONDS = 3
-- A quick double tap must not count as both.
local TOO_FAST = 0.5

local ClassPanel = {}

local colors = Paper.colors

local function moneyText(profile: LobbyState.ProfileState): string
	if profile.status == "Loading" then
		return "Loading your saved money..."
	elseif profile.status == "Failed" then
		return "Your saved money didn't load. We keep trying, and until then you play as Survivor."
	end
	return `You have {Payouts.peso(profile.money)}. A class works in every match.`
end

local function addLine(
	text: string,
	size: number,
	y: number,
	height: number,
	card: Frame
): TextLabel
	local label = Paper.text(text, size, 0, card)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Position = UDim2.fromOffset(6, y)
	label.Size = UDim2.new(1, -12, 0, height)
	return label
end

local function makeCard(class: Classes.Class, isUsed: boolean, parent: Instance): Frame
	local card = Instance.new("Frame")
	card.Name = class.id
	card.BackgroundColor3 = colors.card
	card.BorderSizePixel = 0
	card.Size = UDim2.fromOffset(LobbyLayout.CARD.width, LobbyLayout.CARD.height)
	card.Parent = parent
	Paper.round(8, card)
	Paper.stroke(if isUsed then colors.green else colors.edge, if isUsed then 4 else 2, card)
	addLine(ClassPictures.of(class.id), 44, 6, 54, card)
	addLine(class.name, 21, 62, 24, card)
	local text = addLine(class.text, 16, 88, 68, card)
	text.TextColor3 = colors.faint
	text.TextYAlignment = Enum.TextYAlignment.Top
	return card
end

function ClassPanel.new(screen: ScreenGui, send: Send, onClose: () -> ()): ClassPanel
	local latest: LobbyState.ProfileState? = nil
	-- The class whose button was tapped once.
	local sureAbout: string? = nil
	local askedAt = 0
	local columns = #Classes

	local panel = Paper.panel("ClassPanel", 0, screen)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	local setOpen = Paper.popup(panel, true)
	Paper.header("Classes", panel, onClose)
	local money = Paper.text("", 19, 1, panel)
	money.AutomaticSize = Enum.AutomaticSize.None
	money.Size = UDim2.new(1, 0, 0, MONEY_HEIGHT)
	money.TextXAlignment = Enum.TextXAlignment.Left
	money.TextColor3 = colors.faint

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollingDirection = Enum.ScrollingDirection.X
	list.ScrollBarThickness = SCROLL_BAR
	list.ScrollBarImageColor3 = colors.wood
	list.LayoutOrder = 2
	list.Parent = panel

	local draw: () -> ()

	local function buy(class: Classes.Class)
		if sureAbout == class.id then
			if os.clock() - askedAt < TOO_FAST then
				return
			end
			sureAbout = nil
			send("BuyClass", class.id)
			draw()
			return
		end
		sureAbout = class.id
		askedAt = os.clock()
		local mine = askedAt
		draw()
		task.delay(SURE_SECONDS, function()
			if sureAbout == class.id and askedAt == mine then
				sureAbout = nil
				draw()
			end
		end)
	end

	local function addClass(class: Classes.Class, index: number, profile: LobbyState.ProfileState)
		local card = makeCard(class, profile.class == class.id, list)
		card.Position = UDim2.fromOffset(LobbyLayout.place(index, columns))

		-- `half` is 1 or 2 for two buttons beside each other, or nil for one wide button.
		local function add(text: string, color: Color3, half: number?, press: () -> ())
			local button = Paper.button(text, color, 1, card, press)
			button.TextSize = 20
			button.Size =
				UDim2.new(if half then 0.5 else 1, if half then -9 else -12, 0, BUTTON_HEIGHT)
			button.Position = UDim2.new(
				if half == 2 then 0.5 else 0,
				if half == 2 then 3 else 6,
				1,
				-BUTTON_HEIGHT - 6
			)
		end

		if profile.class == class.id then
			local label = addLine("In use", 22, 0, BUTTON_HEIGHT, card)
			label.Position = UDim2.new(0, 6, 1, -BUTTON_HEIGHT - 6)
			label.TextColor3 = colors.green
		elseif table.find(profile.classes, class.id) then
			add("Use", colors.green, nil, function()
				send("ChooseClass", class.id)
			end)
		elseif sureAbout == class.id then
			add("Sure?", colors.red, nil, function()
				buy(class)
			end)
		else
			local isEnough = profile.status == "Ready" and profile.money >= class.price
			local hasPass = class.passId ~= 0
			-- It can still be pressed, because then the server says what is wrong.
			local color = if isEnough then colors.green else colors.gray
			add(Payouts.peso(class.price), color, if hasPass then 1 else nil, function()
				if isEnough then
					buy(class)
				else
					send("BuyClass", class.id)
				end
			end)
			if hasPass then
				add("Robux", colors.wood, 2, function()
					MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, class.passId)
				end)
			end
		end
	end

	function draw()
		local profile = latest
		if profile == nil then
			return
		end
		money.Text = if profile.isBusy then "Saving..." else moneyText(profile)
		local scrolled = list.CanvasPosition
		Ui.clearRows(list)
		for index, class in Classes do
			addClass(class, index, profile)
		end
		list.CanvasPosition = scrolled
	end

	local function arrange()
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return
		end
		local size = screen.AbsoluteSize
		local scale = PhoneLayout.scale(camera.ViewportSize.Y)
		local grid = LobbyLayout.grid(#Classes, size.X, size.Y, scale, AROUND_X, AROUND_Y)
		columns = grid.columns
		panel.Size = UDim2.fromOffset(grid.width + AROUND_X, 0)
		list.Size = UDim2.new(1, 0, 0, grid.height + SCROLL_BAR)
		list.CanvasSize = UDim2.fromOffset(grid.fullWidth, 0)
		draw()
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	arrange()

	local shown = ""
	return {
		update = function(state)
			-- Redrawing would interrupt a tap, so only do it when something changed.
			local profile = state.profile
			local classes = table.concat(profile.classes, " ")
			local text =
				`{profile.status} {profile.money} {profile.class} {profile.isBusy} {classes}`
			latest = profile
			if text ~= shown then
				shown = text
				draw()
			end
		end,
		setOpen = setOpen,
	}
end

return ClassPanel
