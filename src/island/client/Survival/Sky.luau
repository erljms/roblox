--!strict
-- Day and night. The server sends how much of the day is over only when its speed changes, and this works out the
-- hour in between. Typhoon darkens the sky with clouds and color effects instead, so the two don't fight.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Survival"))
local SkyRules = require(Shared:WaitForChild("Survival"):WaitForChild("Sky"))
local SurvivalMessages = require(Shared:WaitForChild("Survival"):WaitForChild("Messages"))
local WeatherMessages = require(Shared:WaitForChild("Typhoon"):WaitForChild("Messages"))

local Sky = {}

local light = Config.light

local function mix(night: { number }, day: { number }, share: number): Color3
	local from = Color3.fromRGB(night[1], night[2], night[3])
	return from:Lerp(Color3.fromRGB(day[1], day[2], day[3]), share)
end

local function read(name: string): number
	local value = Workspace:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

-- Above 1 when the day changed since the server sent something.
local function dayShare(): number
	local seconds = Workspace:GetServerTimeNow() - read(WeatherMessages.dayShareAt)
	return read(WeatherMessages.dayShare)
		+ read(WeatherMessages.dayShareSpeed) * math.max(seconds, 0)
		+ read(SurvivalMessages.skyAhead)
end

function Sky.start()
	task.spawn(function()
		while true do
			local hour = SkyRules.hourAt(dayShare())
			local share = SkyRules.daylight(hour)
			Lighting.ClockTime = hour
			Lighting.Brightness = light.nightBrightness
				+ (light.dayBrightness - light.nightBrightness) * share
			Lighting.Ambient = mix(light.nightAmbient, light.dayAmbient, share)
			Lighting.OutdoorAmbient = mix(light.nightOutdoor, light.dayOutdoor, share)
			task.wait(light.updateSeconds)
		end
	end)
end

return Sky
