--!strict
-- Buttons for testing the weather, only while Debug.enabled is on. The server checks that too.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Messages = require(Shared:WaitForChild("Typhoon"):WaitForChild("Messages"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local Pictures = require(script.Parent:WaitForChild("Pictures"))
local Weather = require(script.Parent:WaitForChild("Weather"))

local TestButtons = {}

local FEET_BELOW_MIDDLE = 3
local METER_SECONDS = 0.25

local RAINS = { "Short", "Normal", "Long" }
local SPEEDS = { 1, 10, 60 }

-- The wind this player feels, and how fast they really move. For screenshots.
local function windText(): string
	local player = Players.LocalPlayer
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local felt = player:GetAttribute(Messages.windFelt)
	if type(felt) ~= "number" or felt <= 0 or root == nil or not root:IsA("BasePart") then
		return "No wind here"
	end
	local at = root.Position
	task.wait(METER_SECONDS)
	local moved = root.Position - at
	local speed = Vector3.new(moved.X, 0, moved.Z).Magnitude / METER_SECONDS
	return string.format("Wind: %.1f. You move %.0f", felt, speed)
end

-- How deep this player stands in the flood, and whether Roblox lets them swim. For screenshots.
local function meterText(): string
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local y = Weather.floodY()
	if y == nil or humanoid == nil or root == nil or not root:IsA("BasePart") then
		return "No flood"
	end
	local depth = math.max(y - (root.Position.Y - FEET_BELOW_MIDDLE), 0)
	return string.format("Water: %.1f studs. %s", depth, humanoid:GetState().Name)
end

function TestButtons.start(screen: ScreenGui, topBar: Frame)
	local remote = Remotes.get(Messages.test)
	local panel = Ui.panel("WeatherTests", 230, screen)
	panel.AnchorPoint = Vector2.new(1, 0.5)
	panel.Position = UDim2.new(1, -12, 0.5, 0)
	panel.Visible = false
	Ui.scale(panel)

	local signal, rain, speed = 1, 1, 1
	local count = 0
	local function add(text: string, press: () -> ()): TextButton
		count += 1
		local button = Ui.button(text, Ui.colors.quiet, count, panel, press)
		button.Size = UDim2.new(1, 0, 0, 38)
		button.TextSize = 16
		return button
	end

	-- A button that shows a value, and goes to the next one when pressed.
	local function addChoice(words: () -> string, change: () -> ())
		local button: TextButton? = nil
		button = add(words(), function()
			change()
			if button then
				button.Text = words()
			end
		end)
	end
	addChoice(function()
		return `Signal: {signal}`
	end, function()
		signal = signal % 5 + 1
	end)
	addChoice(function()
		return `Rain: {RAINS[rain]}`
	end, function()
		rain = rain % #RAINS + 1
	end)
	add("Start this typhoon", function()
		remote:FireServer("Typhoon", signal, RAINS[rain])
	end)
	add("Deep flood now", function()
		remote:FireServer("DeepFlood")
	end)
	add("Skip ahead", function()
		remote:FireServer("Skip")
	end)
	addChoice(function()
		return `Speed: {SPEEDS[speed]}`
	end, function()
		speed = speed % #SPEEDS + 1
		remote:FireServer("Speed", SPEEDS[speed])
	end)
	add("Sea pulls back now", function()
		remote:FireServer("Sea")
	end)
	add("Crates on the beach", function()
		remote:FireServer("Crates", signal)
	end)
	add("Start a drought", function()
		remote:FireServer("Drought")
	end)
	add("Fire in my house", function()
		remote:FireServer("Fire")
	end)
	add("Landslides now", function()
		remote:FireServer("Landslide")
	end)

	add("Stumble", function()
		remote:FireServer("Stumble")
	end)
	if Pictures.isAllowed() then
		addChoice(function()
			return if Pictures.isOn() then `Pictures ({Pictures.countText()})` else "Our own shapes"
		end, function()
			Pictures.setOn(not Pictures.isOn())
		end)
	end
	local meter = Ui.text("No flood", 16, count + 1, panel)
	task.spawn(function()
		while true do
			meter.Text = `{meterText()}\n{windText()}`
			task.wait(METER_SECONDS)
		end
	end)

	Ui.topBarButton("Weather", Ui.colors.warning, 7, topBar, function()
		panel.Visible = not panel.Visible
	end)
end

return TestButtons
