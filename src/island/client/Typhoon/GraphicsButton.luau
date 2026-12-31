--!strict
-- The button for low graphics in the menu, and the check that turns it on for slow devices.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Graphics"))
local Graphics = require(Shared:WaitForChild("Graphics"))

local GameMenu = require(script.Parent.Parent:WaitForChild("GameMenu"))

local GraphicsButton = {}

local ORDER = 1
-- A longer frame than this is a window in the background or a long load, not a slow device.
local LONGEST_FRAME = 1

local function words(): string
	return if Graphics.isLow() then "Graphics: Low" else "Graphics: Normal"
end

local function checkDevice()
	local check = Config.check
	task.wait(check.waitSeconds)
	local rates: { number } = {}
	for _ = 1, check.rounds do
		local frames, spent = 0, 0
		while spent < check.roundSeconds do
			local delta = RunService.Heartbeat:Wait()
			if delta < LONGEST_FRAME then
				frames += 1
				spent += delta
			end
		end
		if Graphics.hasChosen() then
			return
		end
		table.insert(rates, frames / spent)
		if Graphics.isSlow(rates) then
			Graphics.suggestLow()
			return
		end
	end
end

function GraphicsButton.start()
	local button = GameMenu.add(words(), ORDER, function()
		Graphics.choose(not Graphics.isLow())
	end, true)
	Graphics.changed:connect(function()
		button.Text = words()
	end)
	task.spawn(checkDevice)
end

return GraphicsButton
