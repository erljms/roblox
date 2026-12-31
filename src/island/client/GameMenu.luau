--!strict
-- The gear at the top right, and its menu for what players rarely need: graphics and going back to the lobby.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ui = require(Shared:WaitForChild("Ui"))

local GameMenu = {}

local WIDTH = 300
local GEAR = 44
local FROM_RIGHT = 12
local CLOSE_ORDER = 100
-- Over the bag and the other panels, and under the result of the match.
local DISPLAY_ORDER = 20

local card: Frame?
local screens: { ScreenGui } = {}

local function start(): Frame
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- In the middle, because Roblox's list of players covers the place under the gear.
	local menuScreen = Ui.screen("GameMenu", playerGui)
	menuScreen.DisplayOrder = DISPLAY_ORDER
	local panel = Ui.panel("Menu", WIDTH, menuScreen)
	panel.Visible = false
	Ui.scale(panel)
	Ui.placeInMiddle(panel, menuScreen, nil, 0, 0)
	Ui.text("Menu", 24, 0, panel)
	Ui.button("Close", Ui.colors.quiet, CLOSE_ORDER, panel, function()
		panel.Visible = false
	end)

	-- Beside Roblox's own buttons, where none of our panels can cover it.
	local gearScreen = Ui.screen("Gear", playerGui)
	gearScreen.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	gearScreen.DisplayOrder = DISPLAY_ORDER
	local gear = Ui.button("⚙️", Ui.colors.panel, 1, gearScreen, function()
		panel.Visible = not panel.Visible
	end)
	gear.Name = "Gear"
	gear.AnchorPoint = Vector2.new(1, 0.5)
	gear.Position = UDim2.new(1, -FROM_RIGHT, 0.5, 0)
	gear.Size = UDim2.fromOffset(GEAR, GEAR)
	gear.BackgroundTransparency = 0.15
	gear.TextSize = 24

	screens = { menuScreen, gearScreen }
	card = panel
	return panel
end

-- Adds a button to the menu. It closes the menu, unless `staysOpen`.
function GameMenu.add(text: string, order: number, press: () -> (), staysOpen: boolean?): TextButton
	local panel = card or start()
	return Ui.button(text, Ui.colors.quiet, order, panel, function()
		if not staysOpen then
			panel.Visible = false
		end
		press()
	end)
end

-- For the end of the match.
function GameMenu.hide()
	for _, screen in screens do
		screen.Enabled = false
	end
end

return GameMenu
