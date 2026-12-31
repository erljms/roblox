--!strict
-- The match screen: going back to the lobby, ending your run, and the result at the end.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MatchScreenState = require(Shared:WaitForChild("MatchScreenState"))
local Money = Shared:WaitForChild("Money")
local Messages = require(Money:WaitForChild("Messages"))
local Payouts = require(Money:WaitForChild("Payouts"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local Dock = require(script.Parent:WaitForChild("Dock"))
local GameMenu = require(script.Parent:WaitForChild("GameMenu"))
local NoticeArea = require(script.Parent:WaitForChild("NoticeArea"))
local TopLabels = require(script.Parent:WaitForChild("TopLabels"))

local CARD_WIDTH = 360
local REJOIN_TEXT =
	"You can rejoin while someone else is still in this match. If you're the last one here, it ends."
local OUT_TEXT = "You're out, so you can't come back to this match."

local RESULT_ORDER = 40
local LOBBY_ORDER = 2
local FAILED_SECONDS = 6

local MatchScreen = {}

local function centeredCard(name: string, screen: ScreenGui): Frame
	local panel = Ui.panel(name, CARD_WIDTH, screen)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.4)
	panel.Visible = false
	Ui.scale(panel)
	return panel
end

-- What this player gets in the lobby. It can arrive a moment after the result.
local function addTakenHome(card: Frame)
	local player = Players.LocalPlayer
	local label = Ui.text("", 18, 2, card)
	local function update()
		local amount = player:GetAttribute(Messages.takenHome)
		label.Visible = type(amount) == "number" and amount > 0
		label.Text = if type(amount) == "number"
			then `{Payouts.peso(amount)} goes to your saved money`
			else ""
	end
	player:GetAttributeChangedSignal(Messages.takenHome):Connect(update)
	update()
end

local function isOut(): boolean
	return Players.LocalPlayer:GetAttribute("LifeState") == "Out"
end

local function endRun()
	Remotes.get("SurvivalRequest"):FireServer("EndRun")
end

-- Asks again, because nobody can undo it.
local function endRunCard(screen: ScreenGui): Frame
	local card = centeredCard("EndRun", screen)
	Ui.text("End your run?", 24, 1, card)
	Ui.text(
		"You can't come back to this match, and you can't win it any more. Your house stays for your team.",
		17,
		2,
		card
	)
	Ui.button("End my run", Ui.colors.warning, 3, card, function()
		card.Visible = false
		endRun()
	end)
	Ui.button("Keep playing", Ui.colors.quiet, 4, card, function()
		card.Visible = false
	end)
	return card
end

function MatchScreen.start()
	local actionRemote = Remotes.get("MatchAction")
	local function send(action: MatchScreenState.MatchAction)
		actionRemote:FireServer(action)
	end

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local screen = Ui.screen("Match", playerGui)

	local showNotice = NoticeArea.addText("MatchNotice", 4)
	Remotes.get("LeaveFailed").OnClientEvent:Connect(function()
		showNotice(
			"Couldn't go back to the lobby. Keep playing, or try again in a moment.",
			FAILED_SECONDS
		)
	end)

	local confirm = centeredCard("Confirm", screen)
	Ui.text("Go back to the lobby?", 24, 1, confirm)
	local explanation = Ui.text("", 17, 2, confirm)
	local endCard = endRunCard(screen)
	Ui.button("Back to lobby", Ui.colors.main, 3, confirm, function()
		confirm.Visible = false
		if isOut() then
			endRun()
		else
			send("LeaveMatch")
		end
	end)
	local endButton = Ui.button("End my run", Ui.colors.warning, 4, confirm, function()
		confirm.Visible = false
		endCard.Visible = true
	end)
	Ui.button("Stay", Ui.colors.quiet, 5, confirm, function()
		confirm.Visible = false
	end)

	GameMenu.add("Back to lobby", LOBBY_ORDER, function()
		explanation.Text = if isOut() then OUT_TEXT else REJOIN_TEXT
		endButton.Visible = not isOut()
		endCard.Visible = false
		confirm.Visible = true
	end)

	Remotes.get("MatchResult").OnClientEvent:Connect(function(result: MatchScreenState.MatchResult)
		Dock.hide()
		GameMenu.hide()
		TopLabels.hide()
		confirm.Visible = false
		endCard.Visible = false

		-- Over the day, the typhoon banner and whatever else is open.
		screen.DisplayOrder = RESULT_ORDER
		local card = centeredCard("Result", screen)
		card.Position = UDim2.fromScale(0.5, 0.5)
		card.BackgroundTransparency = 0
		card.Visible = true
		Ui.text(if result.won then "You survived!" else "Match over", 32, 1, card)
		addTakenHome(card)
		local countdown = Ui.text("", 18, 3, card)
		for secondsLeft = result.secondsLeft, 1, -1 do
			countdown.Text = `Back to the lobby in {secondsLeft}`
			task.wait(1)
		end
		countdown.Text = "Going back to the lobby..."
	end)
end

return MatchScreen
