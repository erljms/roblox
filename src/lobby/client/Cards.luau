--!strict
-- The cards at the top of the lobby screen: queue, rejoin, invites, traveling, and short messages.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LobbyState = require(Shared:WaitForChild("LobbyState"))
local Ui = require(Shared:WaitForChild("Ui"))

export type Send = (action: LobbyState.LobbyAction, target: number?) -> ()
export type Cards = {
	update: (state: LobbyState.LobbyState) -> (),
	showNotice: (text: string) -> (),
}

local WIDTH = 340
local NOTICE_TIME = 4
local NOTICE_WIDTH = 460

local Cards = {}

function Cards.new(screen: ScreenGui, send: Send): Cards
	local column = Instance.new("Frame")
	column.Name = "Cards"
	column.BackgroundTransparency = 1
	column.AnchorPoint = Vector2.new(0.5, 0)
	column.Position = UDim2.new(0.5, 0, 0, 12)
	column.Size = UDim2.fromOffset(WIDTH, 0)
	column.AutomaticSize = Enum.AutomaticSize.Y
	column.Parent = screen
	Ui.scale(column)
	local columnList = Instance.new("UIListLayout")
	columnList.Padding = UDim.new(0, 8)
	columnList.SortOrder = Enum.SortOrder.LayoutOrder
	columnList.Parent = column

	local function card(name: string, order: number): Frame
		local panel = Ui.panel(name, WIDTH, column)
		panel.LayoutOrder = order
		panel.Visible = false
		return panel
	end

	local travelCard = card("Travel", 1)
	Ui.text("Going to the island...", 20, 1, travelCard)

	local queueCard = card("Queue", 2)
	local queueText = Ui.text("", 20, 1, queueCard)
	Ui.button("Leave queue", Ui.colors.warning, 2, queueCard, function()
		send("LeaveQueue")
	end)

	local inviteCard = card("Invite", 3)
	local inviteText = Ui.text("", 20, 1, inviteCard)
	local inviteFrom: number? = nil
	Ui.button("Join team", Ui.colors.main, 2, inviteCard, function()
		if inviteFrom then
			send("Accept", inviteFrom)
		end
	end)
	Ui.button("No thanks", Ui.colors.quiet, 3, inviteCard, function()
		if inviteFrom then
			send("Decline", inviteFrom)
		end
	end)

	local rejoinCard = card("Rejoin", 4)
	Ui.text("Your match is still going.", 20, 1, rejoinCard)
	Ui.button("Rejoin", Ui.colors.main, 2, rejoinCard, function()
		send("Rejoin")
	end)
	local warning = Ui.text("Starting a new match gives this one up.", 15, 3, rejoinCard)
	warning.TextColor3 = Ui.colors.faint

	-- At the bottom, where it doesn't cover the title of an open panel.
	local noticeCard = Ui.panel("Notice", NOTICE_WIDTH, screen)
	noticeCard.AnchorPoint = Vector2.new(0.5, 1)
	noticeCard.Position = UDim2.new(0.5, 0, 1, -6)
	noticeCard.Visible = false
	Ui.scale(noticeCard)
	local noticeText = Ui.text("", 18, 1, noticeCard)
	local noticeNumber = 0

	return {
		update = function(state)
			travelCard.Visible = state.traveling

			local queue = state.queue
			queueCard.Visible = queue ~= nil and not state.traveling
			if queue then
				queueText.Text = `{queue.count} of {queue.size} players`
					.. if queue.secondsLeft
						then `\nStarts in {queue.secondsLeft}`
						else "\nWaiting for more players"
			end

			-- One invite at a time. Answering it shows the next.
			local from = state.invites[1]
			local sender = if from then Players:GetPlayerByUserId(from) else nil
			inviteFrom = from
			inviteCard.Visible = sender ~= nil and not state.traveling
			if sender then
				inviteText.Text = `{sender.DisplayName} invited you to their team.`
			end

			rejoinCard.Visible = state.canRejoin and not state.traveling
		end,

		showNotice = function(text)
			noticeNumber += 1
			local thisNotice = noticeNumber
			noticeText.Text = text
			noticeCard.Visible = true
			task.delay(NOTICE_TIME, function()
				-- A newer message may have replaced this one.
				if noticeNumber == thisNotice then
					noticeCard.Visible = false
				end
			end)
		end,
	}
end

return Cards
