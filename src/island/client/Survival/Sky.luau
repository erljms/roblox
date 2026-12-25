--!strict
-- Day and night. Works out the time from when the match started, so the server has nothing to send. Typhoon
-- darkens the sky with clouds and color effects instead, so the two don't fight.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Survival"))
local SkyRules = require(Shared:WaitForChild("Survival"):WaitForChild("Sky"))

local Sky = {}

local light = Config.light

local function mix(night: { number }, day: { number }, share: number): Color3
	local from = Color3.fromRGB(night[1], night[2], night[3])
	return from:Lerp(Color3.fromRGB(day[1], day[2], day[3]), share)
end

function Sky.start()
	task.spawn(function()
		while true do
			local startedAt = Workspace:GetAttribute("MatchStartedAt")
			if type(startedAt) == "number" then
				local hour = SkyRules.hourAt(Workspace:GetServerTimeNow() - startedAt)
				local share = SkyRules.daylight(hour)
				Lighting.ClockTime = hour
				Lighting.Brightness = light.nightBrightness
					+ (light.dayBrightness - light.nightBrightness) * share
				Lighting.Ambient = mix(light.nightAmbient, light.dayAmbient, share)
				Lighting.OutdoorAmbient = mix(light.nightOutdoor, light.dayOutdoor, share)
			end
			task.wait(light.updateSeconds)
		end
	end)
end

return Sky
