--!strict
-- Buttons for testing building, only while Debug.enabled is on. The server checks that too.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local OwnHouse = require(script.Parent:WaitForChild("OwnHouse"))

local TestButtons = {}

-- Any house that isn't ours, to try to break into.
local function strangersPiece(): Instance?
	local houses = Workspace:FindFirstChild("Houses")
	for _, house in if houses then houses:GetChildren() else {} do
		if not OwnHouse.owns(house:FindFirstChildOfClass("Model") or house) then
			return house:FindFirstChildOfClass("Model")
		end
	end
	return nil
end

-- Sends requests that a cheater could send. The two snapshots in the server's Output must be the same.
local function sendFakes(remote: RemoteEvent)
	local nan = 0 / 0
	local far = { kind = "Floor", x = 5000, z = 5000, lift = 0, turn = 0 }
	local stranger = strangersPiece()
	local own = OwnHouse.get()
	local ownPiece = own and own.folder:FindFirstChildOfClass("Model")
	local fakes: { { any } } = {
		{ "Start", far },
		{ "Start", { kind = "Floor", x = nan, z = nan, lift = 0, turn = 0 } },
		{ "Start", { kind = "Post", x = 0, z = 0, lift = 500, turn = 0 } },
		{ "Start", { kind = "Baul", x = 0, z = 0, lift = 0, turn = 0 } },
		{ "Start", "house" },
		{ "Place", { kind = "Floor", x = 0, z = 0, storey = 99 } },
		{ "Place", { kind = "Floor", x = nan, z = 0, storey = 1 } },
		{ "Place", { kind = "Floor", x = 20, z = 20, storey = 3 } },
		{ "Place", { kind = "Castle", x = 0, z = 0, storey = 1 } },
		{ "Place", 12 },
		{ "TakeDown", stranger },
		{ "Upgrade", stranger },
		{ "Brace", stranger },
		{ "Brace", Workspace },
		{ "Repair", stranger },
		{ "Take", stranger, "Kahoy", 100 },
		{ "TakeDown", Workspace },
		{ "Take", ownPiece, "Kahoy", 1000000 },
		{ "Take", ownPiece, "Kahoy", -50 },
		{ "Put", ownPiece, "Kahoy", nan },
		{ "Put", ownPiece, "Diamond", 5 },
		{ "GiveMeEverything" },
		{},
	}
	remote:FireServer("Test", "Snapshot")
	task.wait(1.1)
	for index = 1, #fakes do
		remote:FireServer(unpack(fakes[index], 1, 4))
		-- Slow enough that the limit on requests doesn't hide a mistake.
		task.wait(0.12)
	end
	task.wait(1.1)
	remote:FireServer("Test", "Snapshot")
end

function TestButtons.start(screen: ScreenGui, topBar: Frame)
	local remote = Remotes.get("BuildRequest")
	local panel = Ui.panel("BuildTests", 230, screen)
	panel.AnchorPoint = Vector2.new(0, 0.5)
	-- To the right of the buttons that jump to places.
	panel.Position = UDim2.new(0, 190, 0.5, 0)
	panel.Visible = false
	Ui.scale(panel)

	local isWet = false
	local buttons: { { name: string, press: () -> () } } = {
		{
			name = "Free items",
			press = function()
				remote:FireServer("Test", "Items")
			end,
		},
		{
			name = "One team",
			press = function()
				remote:FireServer("Test", "OneTeam")
			end,
		},
		{
			name = "Damage my house",
			press = function()
				remote:FireServer("Test", "Damage")
			end,
		},
		{
			name = "Wet or dry",
			press = function()
				isWet = not isWet
				remote:FireServer("Test", if isWet then "Wet" else "Dry")
			end,
		},
		{
			name = "Where am I",
			press = function()
				remote:FireServer("Test", "WhereAmI")
			end,
		},
		{
			name = "Fake requests",
			press = function()
				sendFakes(remote)
			end,
		},
		{
			name = "40 big houses",
			press = function()
				remote:FireServer("Test", "BigHouses")
			end,
		},
	}
	for index, button in buttons do
		local made = Ui.button(button.name, Ui.colors.quiet, index, panel, button.press)
		made.Size = UDim2.new(1, 0, 0, 40)
		made.TextSize = 16
	end
	Ui.topBarButton("Tests", Ui.colors.warning, 5, topBar, function()
		panel.Visible = not panel.Visible
	end)
end

return TestButtons
