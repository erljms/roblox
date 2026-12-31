--!strict
-- The look of the sky: clouds, colors, and wind that comes in gusts. The wind moves the clouds, the terrain's
-- grass, the plants and the rain. Bad weather makes everything dark, and a drought makes it yellow.
--
-- The time of day belongs to Phase 6, so nothing here sets ClockTime, Brightness or Ambient.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Scenery"))
local TyphoonConfig = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local RiverView = require(Shared:WaitForChild("Island"):WaitForChild("RiverView"))
local SkyRules = require(Shared:WaitForChild("Survival"):WaitForChild("Sky"))
local TreeSway = require(Shared:WaitForChild("Island"):WaitForChild("TreeSway"))
local Zones = require(Shared:WaitForChild("Island"):WaitForChild("Zones"))
local Wind = require(Shared:WaitForChild("Typhoon"):WaitForChild("Wind"))
local Weather = require(script.Parent.Parent:WaitForChild("Typhoon"):WaitForChild("Weather"))

local sky, wind, storm = Config.sky, Config.wind, TyphoonConfig.look

local function toColor(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

-- Studio's templates may already have these, and only one of each works at a time.
local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
clouds.Parent = Workspace.Terrain

local colors = Instance.new("ColorCorrectionEffect")
colors.Name = "IslandColors"
colors.Contrast = sky.contrast
colors.Parent = Lighting

local rays: SunRaysEffect? = nil
if not DeviceSpeed.isPhone() then
	local effect = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
	effect.Parent = Lighting
	rays = effect
end

local water, terrain = Config.river, Workspace.Terrain

local calmTint = toColor(sky.tint)
local rainTint, thunderTint = toColor(storm.rain.tint), toColor(storm.thunder.tint)
local droughtTint = toColor(storm.droughtTint)
local rainClouds, thunderClouds = toColor(storm.rain.cloudColor), toColor(storm.thunder.cloudColor)
local CLEAR_CLOUDS = Color3.new(1, 1, 1)

local function mix(from: number, to: number, share: number): number
	return from + (to - from) * share
end

-- The water of the river and the sea share one look, so it depends on where the camera is.
local function showWater()
	local camera = Workspace.CurrentCamera
	local at = if camera then camera.CFrame.Position else Vector3.zero
	local clear = RiverView.clearShare(at.X, at.Z, Weather.mud())
	terrain.WaterTransparency = mix(water.transparency, water.clearTransparency, clear)
	terrain.WaterReflectance = mix(water.reflectance, water.clearReflectance, clear)
end

local function showSky()
	local share, drought, thunder = Weather.storm(), Weather.drought(), Weather.thunder()
	local rain, worst = storm.rain, storm.thunder
	clouds.Cover = mix(mix(sky.cloudCover, 0.2, drought), storm.cloudCover, share)
	clouds.Density = mix(sky.cloudDensity, storm.cloudDensity, share)
	clouds.Color = CLEAR_CLOUDS:Lerp(rainClouds:Lerp(thunderClouds, thunder), share)
	colors.Saturation = sky.saturation + mix(rain.saturation, worst.saturation, thunder) * share
	local dark = share * mix(storm.nightDarkness, 1, SkyRules.daylight(Lighting.ClockTime))
	colors.Brightness = mix(rain.brightness, worst.brightness, thunder) * dark
	local stormTint = rainTint:Lerp(thunderTint, thunder)
	colors.TintColor = calmTint:Lerp(droughtTint, drought):Lerp(stormTint, dark)
	if rays then
		rays.Enabled = not Graphics.isLow()
		rays.Intensity = sky.sunRays * (1 - share)
	end
end

-- The waves show how hard the wind blows. `speed` is without gusts, or the waves would pump up and down.
local function showWaves(speed: number)
	local rough = math.min(0.4 * Weather.storm() + 0.75 * TreeSway.force(speed), 1)
	terrain.WaterWaveSize = mix(water.waveSize, 1, rough)
	-- One step for each typhoon, because the waves may jump whenever this number changes.
	local waveSpeed = water.waveSpeed + water.waveSpeedPerSignal * Weather.signal()
	if terrain.WaterWaveSpeed ~= waveSpeed then
		terrain.WaterWaveSpeed = waveSpeed
	end
end

local calm = Vector3.new(wind.calm.x, 0, wind.calm.z)

-- The wind without gusts, at the camera.
local function steadyWind(): Vector3
	local state = Weather.state()
	if state == "Signs" then
		return calm.Unit * storm.windSigns
	elseif state == "Siren" then
		return calm.Unit * storm.windSiren
	elseif state == "Eye" then
		return Weather.windTo() * storm.windEye
	elseif state == "Typhoon" then
		local camera = Workspace.CurrentCamera
		local at = if camera then camera.CFrame.Position else Vector3.zero
		local strength = Wind.strength(Weather.signal(), Zones.areaAt(at.X, at.Z))
		return Weather.windTo() * (storm.windTyphoon + storm.windPerStrength * strength)
	end
	return calm
end

local nextGustAt = os.clock() + wind.secondsBetweenGusts[1]
local now = calm
while true do
	showSky()
	showWater()

	local passed = os.clock() - nextGustAt
	local gust = 1
	if passed >= wind.gustSeconds then
		nextGustAt = os.clock()
			+ math.random(wind.secondsBetweenGusts[1], wind.secondsBetweenGusts[2])
	elseif passed > 0 then
		-- Rises and falls once.
		gust = 1 + (wind.gust - 1) * math.sin(passed / wind.gustSeconds * math.pi)
	end
	-- A storm already has strong wind, so its gusts add less.
	gust = mix(gust, 1 + (gust - 1) * 0.3, Weather.storm())
	now = now:Lerp(steadyWind(), 0.15)
	Workspace.GlobalWind = now * gust
	showWaves(now.Magnitude)
	task.wait(wind.updateSeconds)
end
