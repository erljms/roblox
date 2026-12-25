--!strict
-- What a knocked-down player sees: how long they have left, and giving up.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Messages = require(Shared:WaitForChild("Survival"):WaitForChild("Messages"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local DownScreen = {}

local UPDATE_SECONDS = 0.25

local player = Players.LocalPlayer

function DownScreen.start(screen: ScreenGui)
	local request = Remotes.get("SurvivalRequest")
	local card = Ui.panel("Down", 380, screen)
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.new(0.5, 0, 1, -12)
	card.Visible = false
	Ui.scale(card)
	Ui.text("You're knocked down", 26, 1, card)
	local countdown = Ui.text("", 17, 2, card)
	-- Pressed twice, because there is only one life.
	local isSure = false
	local giveUp: TextButton
	giveUp = Ui.button("", Ui.colors.warning, 3, card, function()
		if isSure then
			request:FireServer("GiveUp")
		end
		isSure = true
		giveUp.Text = "Press again to give up"
	end)

	local function update()
		local isDown = player:GetAttribute("LifeState") == "Down"
		card.Visible = isDown
		isSure = false
		giveUp.Text = "Give up"
		while card.Visible and isDown do
			local ends = (player:GetAttribute("StateEnds") or 0) :: number
			local left = math.max(math.ceil(ends - Workspace:GetServerTimeNow()), 0)
			local unit = if left == 1 then "second" else "seconds"
			countdown.Text = `Someone can hold Tulungan to help you up. {left} {unit} left.`
			task.wait(UPDATE_SECONDS)
			isDown = player:GetAttribute("LifeState") == "Down"
		end
	end
	player:GetAttributeChangedSignal("LifeState"):Connect(update)
	task.spawn(update)

	-- Nobody can help themselves. The server refuses it, this only hides the button.
	ProximityPromptService.PromptShown:Connect(function(prompt)
		local character = player.Character
		if
			prompt.Name == Messages.helpPrompt
			and character
			and prompt:IsDescendantOf(character)
		then
			prompt.Enabled = false
		end
	end)
end

return DownScreen
