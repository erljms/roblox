--!strict
-- The sounds that are always around: waves, birds, night insects, rain, the river, the waterfall and the cave.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Sounds"))
local Island = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Typhoon = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Rules = Shared:WaitForChild("Island")
local Cave = require(Rules:WaitForChild("Cave"))
local RiverFlow = require(Rules:WaitForChild("RiverFlow"))
local Shape = require(Rules:WaitForChild("Shape"))
local SoundLevels = require(Shared:WaitForChild("Sounds"):WaitForChild("SoundLevels"))
local Weathers = script.Parent.Parent:WaitForChild("Typhoon")
local Outside = require(Weathers:WaitForChild("Outside"))
local Weather = require(Weathers:WaitForChild("Weather"))
local Voices = require(script.Parent:WaitForChild("Voices"))

local Surroundings = {}

local LOOK_SECONDS = 0.25

local function rainNow(): number
	local state = Weather.state()
	if state == "Typhoon" then
		return Weather.bySignal(Typhoon.look.rainDrops)
	end
	return if state == "Eye" then Config.surroundings.eyeRain else 0
end

local function levelsAt(at: Vector3): SoundLevels.Levels
	return SoundLevels.at({
		inland = Shape.distanceInland(at.X, at.Z),
		y = at.Y,
		hour = Lighting.ClockTime,
		storm = Weather.storm(),
		rain = rainNow(),
		isOutside = Outside.isCamera(),
		isInCave = Cave.contains(at.X, at.Y, at.Z),
	})
end

-- The point of the river closest to the camera, so the whole river sounds with one voice.
local function riverPoint(at: Vector3): Vector3
	local along = RiverFlow.nearest(RiverFlow.river, at.X, at.Z)
	local x, z = RiverFlow.pointAt(RiverFlow.river, along, 0)
	return Vector3.new(x, Weather.floodY() or Island.seaLevel, z)
end

function Surroundings.start()
	local loops: { [string]: Sound } = {}
	local levels: { [string]: number } = {}
	local goals: { [string]: number } = {}
	for name in levelsAt(Vector3.zero) :: any do
		loops[name] = Voices.loop(name)
		levels[name] = 0
	end

	local pool = Island.river.path[1]
	local river = Voices.spot("River", Vector3.zero)
	local riverSound = Voices.loop("River", river)
	local fall = Voices.spot("Waterfall", Vector3.new(pool.x, Island.seaLevel, pool.z))
	local fallSound = Voices.loop("Waterfall", fall)

	local lookedAt = -math.huge
	RunService.Heartbeat:Connect(function(seconds)
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return
		end
		if os.clock() - lookedAt >= LOOK_SECONDS then
			lookedAt = os.clock()
			local at = camera.CFrame.Position
			goals = levelsAt(at) :: any
			river.WorldPosition = riverPoint(at)
			local isHeard = if goals.Cave > 0 then 0 else 1
			for _, sound in { riverSound, fallSound } do
				local reach = sound.RollOffMaxDistance
				local spot = sound.Parent :: Attachment
				local isNear = (spot.WorldPosition - at).Magnitude < reach
				Voices.setLevel(sound, if isNear then isHeard else 0)
			end
		end
		for name, sound in loops do
			levels[name] = SoundLevels.ease(levels[name], goals[name] or 0, seconds)
			Voices.setLevel(sound, levels[name])
		end
	end)
end

return Surroundings
