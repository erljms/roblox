--!strict
-- The team panel: who is in the team and who can be invited.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Joining = require(Shared:WaitForChild("Config"):WaitForChild("Joining"))
local LobbyState = require(Shared:WaitForChild("LobbyState"))
local Ui = require(Shared:WaitForChild("Ui"))
local Paper = require(script.Parent:WaitForChild("Paper"))

export type Send = (action: LobbyState.LobbyAction, target: number?) -> ()
export type TeamPanel = {
	update: (state: LobbyState.LobbyState) -> (),
	setOpen: (isOpen: boolean) -> (),
}

local WIDTH = 360
local LIST_HEIGHT = 260
local ROW_HEIGHT = 52
-- The title, Leave team, the gaps and the edges.
local OTHERS_HEIGHT = Paper.HEADER + 48 + 2 * Paper.GAP + 2 * Paper.PADDING
-- Below the members.
local INVITE_ORDER = 100

local TeamPanel = {}

local colors = Paper.colors

local function nameOf(userId: number): string
	local player = Players:GetPlayerByUserId(userId)
	return if player then player.DisplayName else "Player"
end

local function addRow(name: string, order: number, parent: Instance): Frame
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, ROW_HEIGHT)
	row.BackgroundColor3 = colors.card
	row.BorderSizePixel = 0
	row.LayoutOrder = order
	row.Parent = parent
	Paper.round(8, row)
	local label = Paper.text(name, 21, 0, row)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Position = UDim2.fromOffset(12, 0)
	label.Size = UDim2.new(1, -124, 1, 0)
	label.TextWrapped = false
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.TextXAlignment = Enum.TextXAlignment.Left
	return row
end

function TeamPanel.new(screen: ScreenGui, send: Send, onClose: () -> ()): TeamPanel
	local latest: LobbyState.LobbyState? = nil

	local panel = Paper.panel("TeamPanel", WIDTH, screen)
	local setOpen = Paper.popup(panel, true)
	Paper.header("Your team", panel, onClose)

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = colors.wood
	list.LayoutOrder = 1
	list.Parent = panel
	local rows = Instance.new("UIListLayout")
	rows.Padding = UDim.new(0, 6)
	rows.SortOrder = Enum.SortOrder.LayoutOrder
	rows.Parent = list
	Ui.placeInMiddle(panel, screen, list, OTHERS_HEIGHT, LIST_HEIGHT)

	local leave = Paper.button("Leave team", colors.red, 2, panel, function()
		send("LeaveTeam")
	end)

	local function draw()
		local state = latest
		if state == nil then
			return
		end
		local me = Players.LocalPlayer.UserId
		leave.Visible = #state.team > 1

		Ui.clearRows(list)
		for index, userId in state.team do
			local suffix = if index == 1 and #state.team > 1 then " (leader)" else ""
			addRow(nameOf(userId) .. suffix, index, list)
		end

		if state.team[1] ~= me or #state.team >= Joining.teamSize then
			return
		end
		Paper.text("Invite", 19, INVITE_ORDER, list).TextColor3 = colors.faint
		local others = 0
		for _, player in Players:GetPlayers() do
			if table.find(state.team, player.UserId) then
				continue
			end
			others += 1
			local row = addRow(player.DisplayName, INVITE_ORDER + others, list)
			local invite = Paper.button("Invite", colors.green, 0, row, function()
				send("Invite", player.UserId)
			end)
			invite.Size = UDim2.fromOffset(96, 44)
			invite.AnchorPoint = Vector2.new(1, 0.5)
			invite.Position = UDim2.new(1, -6, 0.5, 0)
		end
		if others == 0 then
			Paper.text("Nobody else is in this lobby yet.", 19, INVITE_ORDER + 1, list)
		end
	end

	Players.PlayerAdded:Connect(draw)
	Players.PlayerRemoving:Connect(function()
		-- The player is still on the list while this runs.
		task.defer(draw)
	end)

	return {
		update = function(state)
			-- Redrawing resets nothing important, but would interrupt a tap, so only do it when needed.
			local before = latest
			latest = state
			if before == nil or table.concat(before.team, ",") ~= table.concat(state.team, ",") then
				draw()
			end
		end,
		setOpen = setOpen,
	}
end

return TeamPanel
