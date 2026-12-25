--!strict
-- Buttons for testing survival, only while Debug.enabled is on. The server checks that too.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local TestButtons = {}

-- Sends requests that a cheater could send while alive. The two snapshots in the server's Output must be the
-- same.
local function sendFakes(remote: RemoteEvent)
	local nan = 0 / 0
	local fakes: { { any } } = {
		{ "GiveUp" },
		{ "GiveUp", 5 },
		{ "Watch", 1 },
		{ "Watch", -1 },
		{ "Watch", nan },
		{ "Watch", 1000000 },
		{ "Watch", {} },
		{ "Watch", "everyone" },
		{ "Watch" },
		{ "HelpUp" },
		{ "Health", 100 },
		{ 5 },
		{},
	}
	remote:FireServer("Test", "Snapshot")
	task.wait(1.1)
	for index = 1, #fakes do
		remote:FireServer(unpack(fakes[index], 1, 2))
		-- Slow enough that the limit on requests doesn't hide a mistake.
		task.wait(0.2)
	end
	task.wait(1.1)
	remote:FireServer("Test", "Snapshot")
end

function TestButtons.start(screen: ScreenGui, topBar: Frame)
	local remote = Remotes.get("SurvivalRequest")
	local panel = Ui.panel("SurvivalTests", 230, screen)
	panel.AnchorPoint = Vector2.new(0, 0.5)
	-- To the right of the item tests.
	panel.Position = UDim2.new(0, 670, 0.5, 0)
	panel.Visible = false
	Ui.scale(panel)

	local function ask(tool: string): () -> ()
		return function()
			remote:FireServer("Test", tool)
		end
	end
	local buttons: { { name: string, press: () -> () } } = {
		{ name = "Very hungry", press = ask("Hungry") },
		{ name = "Water: knees, head, none", press = ask("Flood") },
		{ name = "Wind: 3, 5, none", press = ask("Wind") },
		{ name = "Night or morning", press = ask("Sky") },
		{ name = "Lose 30 health", press = ask("Hurt") },
		{ name = "Knock me down", press = ask("KnockDown") },
		{ name = "Typhoon on or off", press = ask("Typhoon") },
		{ name = "Last week on or off", press = ask("LastWeek") },
		{ name = "Last typhoon ends", press = ask("LastTyphoonEnds") },
		{
			name = "Fake requests",
			press = function()
				sendFakes(remote)
			end,
		},
	}
	for index, button in buttons do
		local made = Ui.button(button.name, Ui.colors.quiet, index, panel, button.press)
		made.Size = UDim2.new(1, 0, 0, 36)
		made.TextSize = 15
	end
	Ui.topBarButton("Survival tests", Ui.colors.warning, 7, topBar, function()
		panel.Visible = not panel.Visible
	end)
end

return TestButtons
