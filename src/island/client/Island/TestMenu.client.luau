--!strict
-- Keeps everything that is only for testing off the screen, so a test looks like the real game. The T key, or a
-- small button on a phone, shows and hides it. Without Debug.enabled there is nothing to hide.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local Ui = require(Shared:WaitForChild("Ui"))

if not Debug.enabled then
	return
end

local KEY = Enum.KeyCode.T
-- After the players' own buttons, and before the test buttons.
local ORDER = 4

-- Listed by name, so a forgotten test button stays in sight, and a real button is never hidden by mistake.
local BUTTONS = {
	["Tests"] = true,
	["Item tests"] = true,
	["Survival tests"] = true,
	["Money tests"] = true,
	["Weather"] = true,
}
local PANELS = { "BuildTests", "ItemTests", "SurvivalTests", "MoneyTests", "WeatherTests" }
local SCREENS = { PlaceButtons = true, AreaReadout = true }

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local topBar = Ui.topBar("MatchTopBar", playerGui)
local isShown = false

local function updateButton(button: Instance)
	if button:IsA("TextButton") and BUTTONS[button.Text] then
		button.Visible = isShown
	end
end

local function updateScreen(screen: Instance)
	if screen:IsA("ScreenGui") and SCREENS[screen.Name] then
		screen.Enabled = isShown
	end
end

local function update()
	for _, button in topBar:GetChildren() do
		updateButton(button)
	end
	for _, screen in playerGui:GetChildren() do
		updateScreen(screen)
	end
	if isShown then
		return
	end
	-- A panel that was left open would stay without the button that closes it.
	for _, name in PANELS do
		local panel = playerGui:FindFirstChild(name, true)
		if panel and panel:IsA("GuiObject") then
			panel.Visible = false
		end
	end
end

local function toggle()
	isShown = not isShown
	update()
end

-- The other scripts can add theirs before or after this one runs.
topBar.ChildAdded:Connect(updateButton)
playerGui.ChildAdded:Connect(updateScreen)
update()

UserInputService.InputBegan:Connect(function(input, wasUsed)
	if not wasUsed and input.KeyCode == KEY then
		toggle()
	end
end)

-- A phone has no keys.
local phoneButton = Ui.topBarButton("Test", Ui.colors.quiet, ORDER, topBar, toggle)
local function updatePhoneButton()
	phoneButton.Visible = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end
UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(updatePhoneButton)
UserInputService:GetPropertyChangedSignal("KeyboardEnabled"):Connect(updatePhoneButton)
updatePhoneButton()
