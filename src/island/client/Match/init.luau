--!strict
-- The match screen: going back to the lobby, and the result at the end.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local MatchScreenState = require(Shared:WaitForChild("MatchScreenState"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local MENU_WIDTH = 210
local CARD_WIDTH = 360

local MatchScreen = {}

local function centeredCard(name: string, screen: ScreenGui): Frame
	local panel = Ui.panel(name, CARD_WIDTH, screen)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.4)
	panel.Visible = false
	Ui.scale(panel)
	return panel
end

function MatchScreen.start()
	local actionRemote = Remotes.get("MatchAction")
	local function send(action: MatchScreenState.MatchAction)
		actionRemote:FireServer(action)
	end

	local screen = Ui.screen("Match", Players.LocalPlayer:WaitForChild("PlayerGui"))

	local confirm = centeredCard("Confirm", screen)
	Ui.text("Go back to the lobby?", 24, 1, confirm)
	Ui.text(
		"You can rejoin while someone else is still in this match. If you're the last one here, it ends.",
		17,
		2,
		confirm
	)
	Ui.button("Back to lobby", Ui.colors.warning, 3, confirm, function()
		confirm.Visible = false
		send("LeaveMatch")
	end)
	Ui.button("Stay", Ui.colors.quiet, 4, confirm, function()
		confirm.Visible = false
	end)

	local menu = Instance.new("Frame")
	menu.Name = "Menu"
	menu.BackgroundTransparency = 1
	menu.Position = UDim2.fromOffset(12, 12)
	menu.Size = UDim2.fromOffset(MENU_WIDTH, 0)
	menu.AutomaticSize = Enum.AutomaticSize.Y
	menu.Parent = screen
	Ui.scale(menu)
	local menuList = Instance.new("UIListLayout")
	menuList.Padding = UDim.new(0, 8)
	menuList.SortOrder = Enum.SortOrder.LayoutOrder
	menuList.Parent = menu

	Ui.button("Back to lobby", Ui.colors.quiet, 1, menu, function()
		confirm.Visible = true
	end)
	if Debug.enabled then
		Ui.button("End match (test)", Ui.colors.warning, 2, menu, function()
			send("EndMatch")
		end)
	end

	Remotes.get("MatchResult").OnClientEvent:Connect(function(result: MatchScreenState.MatchResult)
		menu.Visible = false
		confirm.Visible = false

		local card = centeredCard("Result", screen)
		card.Visible = true
		Ui.text(if result.won then "You survived!" else "Match over", 32, 1, card)
		local countdown = Ui.text("", 18, 2, card)
		for secondsLeft = result.secondsLeft, 1, -1 do
			countdown.Text = `Back to the lobby in {secondsLeft}`
			task.wait(1)
		end
		countdown.Text = "Going back to the lobby..."
	end)
end

return MatchScreen
