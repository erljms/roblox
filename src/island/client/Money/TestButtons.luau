--!strict
-- Buttons for testing money and classes, only while Debug.enabled is on. The server checks that too.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Messages = require(Shared:WaitForChild("Money"):WaitForChild("Messages"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local TestButtons = {}

-- Sends requests that a cheater could send. Do it away from the store: the two snapshots in the server's Output
-- must be the same.
local function sendFakes(remote: RemoteEvent)
	local fakes: { { any } } = {
		{ "Buy" },
		{ "Buy", "Radyo" },
		{ "Buy", "Brace", -4 },
		{ "Buy", "Kahoy" },
		{ "Buy", 1 },
		{ "Buy", 0 / 0 },
		{ "Buy", {} },
		{ "Money", 1000 },
		{ "Sell", "Fish" },
		{ "SellAll", "Fish" },
		{ "SellAll", "Kahoy" },
		{ "Sell", {} },
		{ "Bring" },
		{ "Test", {} },
		{ 5 },
		{},
	}
	remote:FireServer("Test", "Snapshot")
	for index = 1, #fakes do
		-- Slow enough that the limit on requests doesn't hide a mistake.
		task.wait(0.3)
		remote:FireServer(unpack(fakes[index], 1, 3))
	end
	task.wait(1.1)
	remote:FireServer("Test", "Snapshot")
end

function TestButtons.start(screen: ScreenGui, topBar: Frame)
	local remote = Remotes.get(Messages.request)
	local panel = Ui.panel("MoneyTests", 230, screen)
	panel.AnchorPoint = Vector2.new(0, 0.5)
	-- To the right of the survival tests.
	panel.Position = UDim2.new(0, 910, 0.5, 0)
	panel.Visible = false
	Ui.scale(panel)

	local tools = {
		{ "Free money", "Money" },
		{ "Free fish", "Fish" },
		{ "New request", "Request" },
		{ "Next class", "Class" },
		{ "Repaired a house", "Repair" },
		{ "Helped someone up", "Rescue" },
		{ "Found the dog", "Dog" },
		{ "Achievement", "Achievement" },
	}
	local buttons: { { name: string, press: () -> () } } = {
		{
			name = "Fake requests",
			press = function()
				sendFakes(remote)
			end,
		},
	}
	for _, tool in tools do
		table.insert(buttons, {
			name = tool[1],
			press = function()
				remote:FireServer("Test", tool[2])
			end,
		})
	end
	for index, button in buttons do
		local made = Ui.button(button.name, Ui.colors.quiet, index, panel, button.press)
		made.Size = UDim2.new(1, 0, 0, 36)
		made.TextSize = 16
	end
	Ui.topBarButton("Money tests", Ui.colors.warning, 8, topBar, function()
		panel.Visible = not panel.Visible
	end)
end

return TestButtons
