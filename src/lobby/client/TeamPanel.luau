--!strict
-- The team button in the top left, and the panel it opens: who is in the team and who can be invited.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Joining = require(Shared:WaitForChild("Config"):WaitForChild("Joining"))
local LobbyState = require(Shared:WaitForChild("LobbyState"))
local Ui = require(Shared:WaitForChild("Ui"))

export type Send = (action: LobbyState.LobbyAction, target: number?) -> ()
export type TeamPanel = { update: (state: LobbyState.LobbyState) -> () }

local LIST_HEIGHT = 230

local TeamPanel = {}

local function nameOf(userId: number): string
	local player = Players:GetPlayerByUserId(userId)
	return if player then player.DisplayName else "Player"
end

function TeamPanel.new(screen: ScreenGui, send: Send): TeamPanel
	local latest: LobbyState.LobbyState? = nil

	local column = Instance.new("Frame")
	column.Name = "Team"
	column.BackgroundTransparency = 1
	column.Position = UDim2.fromOffset(12, 12)
	column.Size = UDim2.fromOffset(300, 0)
	column.AutomaticSize = Enum.AutomaticSize.Y
	column.Parent = screen
	Ui.scale(column)

	local columnList = Instance.new("UIListLayout")
	columnList.Padding = UDim.new(0, 8)
	columnList.SortOrder = Enum.SortOrder.LayoutOrder
	columnList.Parent = column

	local panel: Frame
	local toggle = Ui.button("Team", Ui.colors.quiet, 1, column, function()
		panel.Visible = not panel.Visible
	end)
	toggle.Size = UDim2.fromOffset(150, 52)

	panel = Ui.panel("TeamPanel", 300, column)
	panel.LayoutOrder = 2
	panel.Visible = false

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Size = UDim2.new(1, 0, 0, LIST_HEIGHT)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 6
	list.LayoutOrder = 1
	list.Parent = panel
	local rows = Instance.new("UIListLayout")
	rows.Padding = UDim.new(0, 6)
	rows.SortOrder = Enum.SortOrder.LayoutOrder
	rows.Parent = list

	local leave = Ui.button("Leave team", Ui.colors.warning, 2, panel, function()
		send("LeaveTeam")
	end)

	local function draw()
		local state = latest
		if state == nil then
			return
		end
		local me = Players.LocalPlayer.UserId
		toggle.Text = `Team {#state.team}/{Joining.teamSize}`
		leave.Visible = #state.team > 1

		Ui.clearRows(list)
		for index, userId in state.team do
			local suffix = if index == 1 and #state.team > 1 then " (leader)" else ""
			Ui.row(nameOf(userId) .. suffix, index, list)
		end

		if state.team[1] ~= me or #state.team >= Joining.teamSize then
			return
		end
		Ui.text("Invite", 16, 100, list).TextColor3 = Ui.colors.faint
		local others = 0
		for _, player in Players:GetPlayers() do
			if table.find(state.team, player.UserId) then
				continue
			end
			others += 1
			local row = Ui.row(player.DisplayName, 100 + others, list)
			local invite = Ui.button("Invite", Ui.colors.main, 0, row, function()
				send("Invite", player.UserId)
			end)
			invite.Size = UDim2.fromOffset(96, 44)
			invite.AnchorPoint = Vector2.new(1, 0.5)
			invite.Position = UDim2.new(1, -6, 0.5, 0)
			invite.TextSize = 17
		end
		if others == 0 then
			Ui.text("Nobody else is in this lobby yet.", 16, 101, list)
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
	}
end

return TeamPanel
