--!strict
-- Mountain fog: the air gets thicker as the camera goes up, and in a storm it is gray everywhere.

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
local stormColor = Color3.fromRGB(storm.fogColor[1], storm.fogColor[2], storm.fogColor[3])

while true do
	local camera = Workspace.CurrentCamera
	if camera then
		local height = camera.CFrame.Position.Y
		local share = math.clamp((height - fog.startY) / (fog.fullY - fog.startY), 0, 1)
		local density = fog.lowDensity + (fog.highDensity - fog.lowDensity) * share
		local bad = Weather.storm()
		atmosphere.Density = density + math.max(storm.fogDensity - density, 0) * bad
		atmosphere.Haze = fog.haze + (storm.fogHaze - fog.haze) * bad
		atmosphere.Color = clearColor:Lerp(stormColor, bad)
	end
	task.wait(fog.updateSeconds)
end
