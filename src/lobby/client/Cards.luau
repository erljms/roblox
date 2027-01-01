--!strict
-- The paper cards at the top of the lobby screen: queue, rejoin, invites and traveling, and the short messages at the
-- bottom.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local LobbyState = require(Shared:WaitForChild("LobbyState"))
local Ui = require(Shared:WaitForChild("Ui"))
local Paper = require(script.Parent:WaitForChild("Paper"))

export type Send = (action: LobbyState.LobbyAction, target: number?) -> ()
export type Cards = {
	update: (state: LobbyState.LobbyState) -> (),
	showNotice: (text: string) -> (),
	-- The picture buttons are hidden while a panel is open, and messages move down to stay clear of it.
	setPanelOpen: (isOpen: boolean) -> (),
}

local WIDTH = 320
local NOTICE_TIME = 4
local NOTICE_WIDTH = 440
local FILL = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local Cards = {}

local colors = Paper.colors

-- A bar that fills up. Returns a function that sets how full it is, from 0 to 1.
local function addBar(order: number, parent: Instance): (share: number) -> ()
	local back = Instance.new("Frame")
	back.Name = "Bar"
	back.Size = UDim2.new(1, 0, 0, 14)
	back.BackgroundColor3 = colors.barBack
	back.BorderSizePixel = 0
	back.LayoutOrder = order
	back.Parent = parent
	Paper.round(7, back)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = colors.green
	fill.BorderSizePixel = 0
	fill.Parent = back
	Paper.round(7, fill)
	return function(share)
		TweenService:Create(fill, FILL, { Size = UDim2.fromScale(share, 1) }):Play()
	end
end

function Cards.new(screen: ScreenGui, playerGui: Instance, send: Send): Cards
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
	columnList.Padding = UDim.new(0, 16)
	columnList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	columnList.SortOrder = Enum.SortOrder.LayoutOrder
	columnList.Parent = column

	local function card(name: string, order: number): (Frame, (isOpen: boolean) -> ())
		local panel = Paper.panel(name, WIDTH, column)
		panel.LayoutOrder = order
		return panel, Paper.popup(panel, false)
	end

	local travelCard, showTravel = card("Travel", 1)
	Paper.text("Going to the island...", 24, 1, travelCard)

	local queueCard, showQueue = card("Queue", 2)
	local queueText = Paper.text("", 24, 1, queueCard)
	local setBar = addBar(2, queueCard)
	local queueTime = Paper.text("", 19, 3, queueCard)
	queueTime.TextColor3 = colors.faint
	Paper.button("Leave queue", colors.red, 4, queueCard, function()
		send("LeaveQueue")
	end)

	local inviteCard, showInvite = card("Invite", 3)
	local inviteText = Paper.text("", 22, 1, inviteCard)
	local inviteFrom: number? = nil
	Paper.button("Join team", colors.green, 2, inviteCard, function()
		if inviteFrom then
			send("Accept", inviteFrom)
		end
	end)
	Paper.button("No thanks", colors.gray, 3, inviteCard, function()
		if inviteFrom then
			send("Decline", inviteFrom)
		end
	end)

	local rejoinCard, showRejoin = card("Rejoin", 4)
	Paper.text("Your match is still going.", 22, 1, rejoinCard)
	Paper.button("Rejoin", colors.green, 2, rejoinCard, function()
		send("Rejoin")
	end)
	local warning = Paper.text("Starting a new match gives this one up.", 17, 3, rejoinCard)
	warning.TextColor3 = colors.faint

	-- In front of an open panel.
	local noticeScreen = Ui.screen("LobbyNotice", playerGui)
	noticeScreen.DisplayOrder = 1
	local noticeCard = Paper.panel("Notice", NOTICE_WIDTH, noticeScreen)
	local showNoticeCard = Paper.popup(noticeCard, true)
	local noticeText = Paper.text("", 20, 1, noticeCard)
	local noticeNumber = 0
	local isPanelOpen = false
	local function placeNotice()
		if isPanelOpen then
			noticeCard.AnchorPoint = Vector2.new(0.5, 1)
			noticeCard.Position = UDim2.new(0.5, 0, 1, -8)
		else
			Ui.placeAboveDock(noticeCard, DeviceSpeed.isPhone(), 8)
		end
	end
	noticeScreen:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeNotice)
	DeviceSpeed.changed(placeNotice)
	placeNotice()

	local function showNotice(text: string)
		noticeNumber += 1
		local thisNotice = noticeNumber
		noticeText.Text = text
		showNoticeCard(true)
		task.delay(NOTICE_TIME, function()
			-- A newer message may have replaced this one.
			if noticeNumber == thisNotice then
				showNoticeCard(false)
			end
		end)
	end

	return {
		update = function(state)
			showTravel(state.traveling)

			local queue = state.queue
			showQueue(queue ~= nil and not state.traveling)
			if queue then
				queueText.Text = `{queue.count} of {queue.size} players`
				queueTime.Text = if queue.secondsLeft
					then `Starts in {queue.secondsLeft}`
					else "Waiting for more players"
				setBar(queue.count / queue.size)
			end

			-- One invite at a time. Answering it shows the next.
			local from = state.invites[1]
			local sender = if from then Players:GetPlayerByUserId(from) else nil
			-- The card itself is hidden behind an open panel.
			if sender and from ~= inviteFrom and isPanelOpen then
				showNotice(`{sender.DisplayName} invited you to their team. Close this to answer.`)
			end
			inviteFrom = from
			showInvite(sender ~= nil and not state.traveling)
			if sender then
				inviteText.Text = `{sender.DisplayName} invited you to their team.`
			end

			showRejoin(state.canRejoin and not state.traveling)
		end,

		showNotice = showNotice,

		setPanelOpen = function(isOpen)
			isPanelOpen = isOpen
			column.Visible = not isOpen
			placeNotice()
		end,
	}
end

return Cards
