--!strict
-- What always shows at the edges of the lobby screen: your team and saved money in the row at the top, beside Roblox's own
-- buttons, and your class at the bottom right.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bonus = require(Shared:WaitForChild("Classes"):WaitForChild("Bonus"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Joining = require(Shared:WaitForChild("Config"):WaitForChild("Joining"))
local LobbyState = require(Shared:WaitForChild("LobbyState"))
local Payouts = require(Shared:WaitForChild("Money"):WaitForChild("Payouts"))
local Ui = require(Shared:WaitForChild("Ui"))
local ClassPictures = require(script.Parent:WaitForChild("ClassPictures"))
local Paper = require(script.Parent:WaitForChild("Paper"))

export type Corners = {
	update: (state: LobbyState.LobbyState) -> (),
}

local SLOT, SLOT_GAP = 38, 8
local COUNT_UP = TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local Corners = {}

local colors = Paper.colors

-- One round place in the team. Returns a function that puts a player in it, or nobody.
local function makeSlot(order: number, parent: Instance, press: () -> ()): (userId: number?) -> ()
	local slot = Paper.button("+", colors.barBack, order, parent, press)
	slot.Name = "Slot"
	slot.Size = UDim2.fromOffset(SLOT, SLOT)
	slot.TextSize = 26
	local corner = slot:FindFirstChildOfClass("UICorner")
	local stroke = slot:FindFirstChildOfClass("UIStroke")
	if corner and stroke then
		corner.CornerRadius = UDim.new(0.5, 0)
		stroke.Color = colors.wood
		stroke.Thickness = 3
	end
	local picture = Instance.new("ImageLabel")
	picture.BackgroundTransparency = 1
	picture.Size = UDim2.fromScale(1, 1)
	picture.Parent = slot
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = picture

	return function(userId)
		local player = if userId then Players:GetPlayerByUserId(userId) else nil
		slot.BackgroundColor3 = if userId then colors.card else colors.barBack
		slot.TextColor3 = if userId then colors.text else colors.wood
		-- The first letter shows until the picture has loaded.
		slot.Text = if player then string.upper(string.sub(player.Name, 1, 1)) else "+"
		picture.Image = if userId
			then `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`
			else ""
	end
end

function Corners.new(screen: ScreenGui, playerGui: Instance, onTeam: () -> ()): Corners
	local top = Ui.screen("LobbyTop", playerGui)
	top.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets

	local team = Instance.new("Frame")
	team.Name = "Team"
	team.BackgroundTransparency = 1
	team.AnchorPoint = Vector2.new(0, 0.5)
	team.Position = UDim2.new(0, 12, 0.5, 0)
	team.Size = UDim2.fromOffset(Joining.teamSize * (SLOT + SLOT_GAP), SLOT)
	team.Parent = top
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, SLOT_GAP)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = team
	local slots = {}
	for index = 1, Joining.teamSize do
		table.insert(slots, makeSlot(index, team, onTeam))
	end

	local purse = Instance.new("Frame")
	purse.Name = "Money"
	purse.BackgroundColor3 = colors.paper
	purse.AnchorPoint = Vector2.new(1, 0.5)
	purse.Position = UDim2.new(1, -12, 0.5, 0)
	purse.Size = UDim2.fromOffset(0, SLOT)
	purse.AutomaticSize = Enum.AutomaticSize.X
	purse.Parent = top
	Paper.round(8, purse)
	Paper.stroke(colors.wood, 3, purse)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	padding.Parent = purse
	local money = Paper.text("...", 26, 1, purse)
	money.AutomaticSize = Enum.AutomaticSize.X
	money.Size = UDim2.fromScale(0, 1)
	money.TextWrapped = false
	money.TextColor3 = colors.money

	local counter = Instance.new("NumberValue")
	counter.Changed:Connect(function(value)
		money.Text = Payouts.peso(math.round(value))
	end)

	local badge = Paper.panel("YourClass", 190, screen)
	badge.AnchorPoint = Vector2.new(1, 1)
	badge.Position = UDim2.new(1, -16, 1, -16)
	Ui.scale(badge)
	local badgeText = Paper.text("", 22, 1, badge)
	-- Roblox's jump button is there on a phone. The Classes button shows the class too.
	local function placeBadge()
		badge.Visible = badgeText.Text ~= "" and not DeviceSpeed.isPhone()
	end
	DeviceSpeed.changed(placeBadge)
	placeBadge()

	local shownTeam = ""
	local shownMoney: number? = nil
	return {
		update = function(state)
			local members = table.concat(state.team, ",")
			if members ~= shownTeam then
				shownTeam = members
				for index, setPlayer in slots do
					setPlayer(state.team[index])
				end
			end

			local profile = state.profile
			if profile.status == "Ready" and profile.money ~= shownMoney then
				shownMoney = profile.money
				if profile.money == counter.Value then
					-- Nothing changes, so the text has to be set here.
					money.Text = Payouts.peso(profile.money)
				end
				TweenService:Create(counter, COUNT_UP, { Value = profile.money }):Play()
			end

			local class = Bonus.find(profile.class)
			badgeText.Text = if class and profile.status == "Ready"
				then `{ClassPictures.of(class.id)} {class.name}`
				else ""
			placeBadge()
		end,
	}
end

return Corners
