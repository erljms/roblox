--!strict
-- Buttons for testing the weather, only while Debug.enabled is on. The server checks that too.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Messages = require(Shared:WaitForChild("Typhoon"):WaitForChild("Messages"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local TestButtons = {}

local RAINS = { "Short", "Normal", "Long" }
local SPEEDS = { 1, 10, 60 }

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
	add("Skip ahead", function()
		remote:FireServer("Skip")
	end)
	addChoice(function()
		return `Speed: {SPEEDS[speed]}`
	end, function()
		speed = speed % #SPEEDS + 1
		remote:FireServer("Speed", SPEEDS[speed])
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

	Ui.topBarButton("Weather", Ui.colors.warning, 7, topBar, function()
		panel.Visible = not panel.Visible
	end)
end

return TestButtons
