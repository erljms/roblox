--!strict
-- Calm-day looks: drifting clouds, warmer colors, blue-green water, and wind that comes in gusts. The wind
-- moves the clouds, the terrain's grass and the plants.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Scenery"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))

local sky, wind = Config.sky, Config.wind

-- Studio's templates may already have these, and only one of each works at a time.
local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
clouds.Cover = sky.cloudCover
clouds.Density = sky.cloudDensity
clouds.Parent = Workspace.Terrain

local colors = Instance.new("ColorCorrectionEffect")
colors.Name = "IslandColors"
colors.Saturation = sky.saturation
colors.Contrast = sky.contrast
colors.TintColor = Color3.fromRGB(sky.tint[1], sky.tint[2], sky.tint[3])
colors.Parent = Lighting

if not DeviceSpeed.isPhone() then
	local rays = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
	rays.Intensity = sky.sunRays
	rays.Parent = Lighting
end

local water, terrain = Config.river, Workspace.Terrain
terrain.WaterColor = Color3.fromRGB(water.color[1], water.color[2], water.color[3])
terrain.WaterTransparency = water.transparency
terrain.WaterReflectance = water.reflectance
terrain.WaterWaveSize = water.waveSize
terrain.WaterWaveSpeed = water.waveSpeed

local calm = Vector3.new(wind.calm.x, 0, wind.calm.z)
while true do
	Workspace.GlobalWind = calm
	task.wait(math.random(wind.secondsBetweenGusts[1], wind.secondsBetweenGusts[2]))

	local steps = wind.gustSeconds / wind.updateSeconds
	for step = 1, steps do
		-- Rises and falls once.
		local share = math.sin(step / steps * math.pi)
		Workspace.GlobalWind = calm * (1 + (wind.gust - 1) * share)
		task.wait(wind.updateSeconds)
	end
end
