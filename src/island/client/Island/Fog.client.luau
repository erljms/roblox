--!strict
-- Mountain fog: the air gets thicker as the camera goes up, and in a storm it is gray or purple everywhere.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Island"))

local TyphoonConfig = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Weather = require(script.Parent.Parent:WaitForChild("Typhoon"):WaitForChild("Weather"))

local fog, storm = Config.fog, TyphoonConfig.look

-- Studio's templates may already have one, and only one works at a time.
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Parent = Lighting
local clearColor = atmosphere.Color

local function toColor(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local rainColor, thunderColor = toColor(storm.rain.fogColor), toColor(storm.thunder.fogColor)

while true do
	local camera = Workspace.CurrentCamera
	if camera then
		local height = camera.CFrame.Position.Y
		local share = math.clamp((height - fog.startY) / (fog.fullY - fog.startY), 0, 1)
		local density = fog.lowDensity + (fog.highDensity - fog.lowDensity) * share
		local bad, thunder = Weather.storm(), Weather.thunder()
		local rain, worst = storm.rain, storm.thunder
		local thick = rain.fogDensity + (worst.fogDensity - rain.fogDensity) * thunder
		local haze = rain.fogHaze + (worst.fogHaze - rain.fogHaze) * thunder
		atmosphere.Density = density + math.max(thick - density, 0) * bad
		atmosphere.Haze = fog.haze + (haze - fog.haze) * bad
		atmosphere.Color = clearColor:Lerp(rainColor:Lerp(thunderColor, thunder), bad)
	end
	task.wait(fog.updateSeconds)
end
