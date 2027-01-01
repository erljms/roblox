--!strict
-- Buttons for testing items, only while Debug.enabled is on. The server checks that too.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Messages = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local BagData = require(script.Parent:WaitForChild("BagData"))

local SpeedTest = require(script.Parent:WaitForChild("SpeedTest"))

local TestButtons = {}

local TOO_FAR = 60

-- Something that is loaded, but much too far away to gather.
local function farSpot(): any
	local position = BagData.position()
	for _, root in CollectionService:GetTagged(Messages.spotTag) do
		if position and root:IsA("BasePart") and (root.Position - position).Magnitude > TOO_FAR then
			return root:GetAttribute(Messages.spotId)
		end
	end
	return 1
end

-- Sends requests that a cheater could send. The two snapshots in the server's Output must be the same.
local function sendFakes(remote: RemoteEvent)
	local nan = 0 / 0
	local fakes: { { any } } = {
		{ "Gather", farSpot() },
		{ "Gather", -1 },
		{ "Gather", nan },
		{ "Gather", "Kahoy" },
		{ "Gather", {} },
		{ "Craft", "Yero", 1000000 },
		{ "Craft", "Yero", -5 },
		{ "Craft", "Yero", 0.5 },
		{ "Craft", "Yero", nan },
		{ "Craft", "Castle", 1 },
		{ "Craft", { cost = {} }, 1 },
		{ "Use", "Salbabida" },
		{ "Use", "Diamond" },
		{ "Use", 5 },
		{ "ThrowAway", "Kahoy", -50 },
		{ "ThrowAway", "Kahoy", nan },
		{ "ThrowAway", "Kahoy", 0.5 },
		{ "ThrowAway", "Kahoy", 1000000 },
		{ "ThrowAway", "PalakolBasic", 1 },
		{ "GiveMeEverything" },
		{},
	}
	remote:FireServer("Test", "Snapshot")
	task.wait(1.1)
	for index = 1, #fakes do
		remote:FireServer(unpack(fakes[index], 1, 3))
		-- Slow enough that the limit on requests doesn't hide a mistake.
		task.wait(0.12)
	end
	task.wait(1.1)
	remote:FireServer("Test", "Snapshot")
end

function TestButtons.start(screen: ScreenGui, topBar: Frame)
	local remote = Remotes.get("BagRequest")
	local panel = Ui.panel("ItemTests", 230, screen)
	panel.AnchorPoint = Vector2.new(0, 0.5)
	-- To the right of the building tests.
	panel.Position = UDim2.new(0, 430, 0.5, 0)
	panel.Visible = false
	Ui.scale(panel)

	local function ask(tool: string): () -> ()
		return function()
			remote:FireServer("Test", tool)
		end
	end
	local buttons: { { name: string, press: () -> () } } = {
		{ name = "Big bag", press = ask("BigBag") },
		{ name = "Free resources", press = ask("Items") },
		{ name = "Empty my bag", press = ask("Empty") },
		{ name = "Fast growing", press = ask("FastGrowing") },
		{ name = "Go to a stone", press = ask("GoToStone") },
		{ name = "Measure speed", press = SpeedTest.run },
		{
			name = "Fake requests",
			press = function()
				sendFakes(remote)
			end,
		},
	}
	for index, button in buttons do
		local made = Ui.button(button.name, Ui.colors.quiet, index, panel, button.press)
		made.Size = UDim2.new(1, 0, 0, 40)
		made.TextSize = 16
	end
	Ui.topBarButton("Item tests", Ui.colors.warning, 6, topBar, function()
		panel.Visible = not panel.Visible
	end)
end

return TestButtons
