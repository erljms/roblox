--!strict
-- Flashes of lightning in stronger typhoons.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Weather = require(script.Parent:WaitForChild("Weather"))

local Lightning = {}

local look = Config.look
-- Soft on purpose, and far apart, because strong fast flashes can hurt people.
local FLASH = 0.16
local FADE_SECONDS = 0.6

function Lightning.start()
	local flash = Instance.new("ColorCorrectionEffect")
	flash.Name = "Lightning"
	flash.Parent = Lighting
	task.spawn(function()
		while true do
			task.wait(math.random(look.lightningSeconds[1], look.lightningSeconds[2]))
			if Weather.state() == "Typhoon" and Weather.signal() >= look.lightningSignal then
				flash.Brightness = FLASH
				TweenService:Create(flash, TweenInfo.new(FADE_SECONDS), { Brightness = 0 }):Play()
			end
		end
	end)
end

return Lightning
