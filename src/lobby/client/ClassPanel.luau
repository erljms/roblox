--!strict
-- The button in the top bar with your saved money and class, and the panel it opens to buy and choose a class. The
-- server decides; this only shows and asks.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bonus = require(Shared:WaitForChild("Classes"):WaitForChild("Bonus"))
local Classes = require(Shared:WaitForChild("Config"):WaitForChild("Classes"))
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local LobbyState = require(Shared:WaitForChild("LobbyState"))
local Payouts = require(Shared:WaitForChild("Money"):WaitForChild("Payouts"))
local Ui = require(Shared:WaitForChild("Ui"))

export type Send = (action: LobbyState.LobbyAction, target: (number | string)?) -> ()
export type ClassPanel = {
	update: (state: LobbyState.LobbyState) -> (),
	close: () -> (),
}

local WIDTH = 480
local ROW_HEIGHT = 60
local ROW_GAP = 6
local BUTTON_WIDTH = 92
-- The title, your money, Close and the gaps.
local OTHERS_HEIGHT = 156
-- A class costs whole matches of money, so buying takes a second tap within this time.
local SURE_SECONDS = 3
-- A quick double tap must not count as both.
local TOO_FAST = 0.5

local ClassPanel = {}

local function moneyText(profile: LobbyState.ProfileState): string
	if profile.status == "Loading" then
		return "Loading your saved money..."
	elseif profile.status == "Failed" then
		return "Your saved money didn't load. We keep trying, and until then you play as Survivor."
	end
	return `You have {Payouts.peso(profile.money)}. A class works in every match.`
end

-- `onOpen` closes the other panel.
function ClassPanel.new(screen: ScreenGui, topBar: Frame, send: Send, onOpen: () -> ()): ClassPanel
	local latest: LobbyState.ProfileState? = nil
	-- The class whose button was tapped once.
	local sureAbout: string? = nil
	local askedAt = 0

	local panel = Ui.panel("ClassPanel", WIDTH, screen)
	panel.Visible = false
	Ui.scale(panel)
	Ui.text("Classes", 22, 1, panel)
	local money = Ui.text("", 17, 2, panel)

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 6
	list.LayoutOrder = 3
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, ROW_GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	Ui.placeInMiddle(panel, screen, list, OTHERS_HEIGHT, #Classes * (ROW_HEIGHT + ROW_GAP))

	local toggle = Ui.topBarButton("Class", Ui.colors.quiet, 2, topBar, function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			onOpen()
		end
	end)
	if Debug.enabled then
		Ui.topBarButton("Free money (test)", Ui.colors.warning, 3, topBar, function()
			send("TestMoney")
		end)
	end
	Ui.button("Close", Ui.colors.quiet, 4, panel, function()
		panel.Visible = false
	end)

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

	local function addClass(class: Classes.Class, order: number, profile: LobbyState.ProfileState)
		local row = Ui.row(`{class.name}\n{class.text}`, order, list)
		row.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
		local buttons = 0
		local function add(text: string, color: Color3, press: () -> ())
			local button = Ui.button(text, color, 1, row, press)
			button.TextSize = 16
			button.AnchorPoint = Vector2.new(1, 0.5)
			button.Size = UDim2.fromOffset(BUTTON_WIDTH, 48)
			button.Position = UDim2.new(1, -6 - buttons * (BUTTON_WIDTH + 6), 0.5, 0)
			buttons += 1
		end

		if profile.class == class.id then
			add("In use", Ui.colors.row, function() end)
		elseif table.find(profile.classes, class.id) then
			add("Use", Ui.colors.main, function()
				send("ChooseClass", class.id)
			end)
		elseif sureAbout == class.id then
			add("Sure?", Ui.colors.warning, function()
				buy(class)
			end)
		else
			local isEnough = profile.status == "Ready" and profile.money >= class.price
			-- It can still be pressed, because then the server says what is wrong.
			local color = if isEnough then Ui.colors.main else Ui.colors.quiet
			add(Payouts.peso(class.price), color, function()
				if isEnough then
					buy(class)
				else
					send("BuyClass", class.id)
				end
			end)
			if class.passId ~= 0 then
				add("Robux", Ui.colors.quiet, function()
					MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, class.passId)
				end)
			end
		end

		local label = row:FindFirstChildOfClass("TextLabel")
		if label then
			label.Size = UDim2.new(1, -buttons * (BUTTON_WIDTH + 6) - 20, 1, 0)
			label.TextSize = 16
			label.TextWrapped = true
		end
	end

	function draw()
		local profile = latest
		if profile == nil then
			return
		end
		local class = Bonus.find(profile.class)
		toggle.Text = if class and profile.status == "Ready"
			then `{Payouts.peso(profile.money)} | {class.name}`
			else "Class"
		money.Text = if profile.isBusy then "Saving..." else moneyText(profile)
		local scrolled = list.CanvasPosition
		Ui.clearRows(list)
		for order, each in Classes do
			addClass(each, order, profile)
		end
		list.CanvasPosition = scrolled
	end

	local shown = ""
	return {
		update = function(state)
			-- Redrawing would interrupt a tap, so only do it when something changed.
			local profile = state.profile
			local text =
				`{profile.status} {profile.money} {profile.class} {profile.isBusy} {table.concat(
					profile.classes,
					" "
				)}`
			latest = profile
			if text ~= shown then
				shown = text
				draw()
			end
		end,
		close = function()
			panel.Visible = false
		end,
	}
end

return ClassPanel
