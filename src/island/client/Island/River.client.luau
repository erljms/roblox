--!strict
-- White streaks of foam that float down the river and the stream above the waterfall, near the camera, so the water looks
-- like it flows. In a flood they float on top of it, and the waterfall lands on it. This happens only on this
-- player's screen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Scenery"))
local IslandConfig = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Rules = Shared:WaitForChild("Island")
local RiverFlow = require(Rules:WaitForChild("RiverFlow"))
local Shape = require(Rules:WaitForChild("Shape"))
local Tide = require(Shared:WaitForChild("Typhoon"):WaitForChild("Tide"))
local Weather = require(script.Parent.Parent:WaitForChild("Typhoon"):WaitForChild("Weather"))

type Streak = { part: BasePart, along: number, side: number, speed: number }

local river = Config.river
local FOAM = Color3.fromRGB(246, 252, 250)
local FLOOD_FOAM = Color3.fromRGB(river.floodColor[1], river.floodColor[2], river.floodColor[3])
local FLOAT_HEIGHT = 0.05
-- Storms make high waves, which would cover streaks that lie flat on the water. Waves are at most about 1 stud.
local WAVE_SHARE = 0.4
-- How often the bottom of the waterfall follows the flood.
local LIFT_SECONDS = 0.2
-- Streaks rise and sink over this distance, so they don't pop in and out.
local FADE = 12
local SINK_DEPTH = 0.6
local HIDDEN = CFrame.new(0, -400, 0)

type Water = {
	path: { IslandConfig.Place },
	-- Height of its surface.
	y: number,
	-- Streaks stay between these distances from its start.
	from: number,
	to: number,
	reach: number,
	streaks: { Streak },
}

local random = Random.new()

local folder = Instance.new("Folder")
folder.Name = "RiverFoam"
folder.Parent = Workspace

local function makeStreaks(amount: number, reach: number, halfWidth: number): { Streak }
	local streaks: { Streak } = {}
	for _ = 1, amount do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = FOAM
		part.Transparency = 0.2
		part.Size = Vector3.new(random:NextNumber(0.25, 0.7), 0.06, random:NextNumber(1.5, 5))
		part.CFrame = HIDDEN
		part.Parent = folder
		table.insert(streaks, {
			part = part,
			along = random:NextNumber(0, 2 * reach),
			side = random:NextNumber(-halfWidth, halfWidth),
			speed = river.speed * random:NextNumber(0.75, 1.25),
		})
	end
	return streaks
end

local isPhone = DeviceSpeed.isPhone()
local waters: { Water } = {
	{
		path = RiverFlow.river,
		y = IslandConfig.seaLevel,
		from = 0,
		to = RiverFlow.length(RiverFlow.river),
		reach = river.reach,
		streaks = makeStreaks(
			if isPhone then river.phoneStreaks else river.streaks,
			river.reach,
			river.halfWidth
		),
	},
	{
		path = RiverFlow.stream,
		y = IslandConfig.stream.waterY,
		from = 0,
		to = RiverFlow.length(RiverFlow.stream) - river.streamEnd,
		reach = river.streamReach,
		streaks = makeStreaks(
			if isPhone then river.streamPhoneStreaks else river.streamStreaks,
			river.streamReach,
			river.streamHalfWidth
		),
	},
}

local wasNear: { [Water]: boolean } = {}

local function float(water: Water, position: Vector3, delta: number, floodY: number?)
	local isNear = Shape.distanceToPath(water.path, position.X, position.Z) < river.tooFar
	if not isNear and not wasNear[water] then
		return
	end
	wasNear[water] = isNear

	-- How deep the flood is over this water.
	local extra = math.max((floodY or water.y) - water.y, 0)
	local share = math.min(extra / river.fullFlood, 1)
	local speed = 1 + (river.floodSpeed - 1) * share
	local width = 1 + (river.floodWidth - 1) * share
	local top = water.y + extra + FLOAT_HEIGHT + Workspace.Terrain.WaterWaveSize * WAVE_SHARE
	local color = FOAM:Lerp(FLOOD_FOAM, share)

	local drop = Weather.seaDrop()

	local start = RiverFlow.nearest(water.path, position.X, position.Z) - water.reach
	local parts: { BasePart } = {}
	local places: { CFrame } = {}
	for index, streak in water.streaks do
		streak.along += streak.speed * speed * RiverFlow.speedAt(water.path, streak.along) * delta
		-- Keeps the streaks in the stretch of water around the camera.
		local ahead = (streak.along - start) % (2 * water.reach)
		streak.along = start + ahead

		local place = HIDDEN
		if isNear and streak.along > water.from and streak.along < water.to then
			local x, z, flowX, flowZ =
				RiverFlow.pointAt(water.path, streak.along, streak.side * width)
			local toEnd = math.min(
				ahead,
				2 * water.reach - ahead,
				streak.along - water.from,
				water.to - streak.along
			)
			local sink = SINK_DEPTH * (1 - math.clamp(toEnd / FADE, 0, 1))
			-- Before a typhoon the river runs down to a lower sea.
			local down = if drop > 0 and water.y == IslandConfig.seaLevel
				then drop * Tide.share(x, z)
				else 0
			local spot = Vector3.new(x, top - sink - down, z)
			place = CFrame.lookAlong(spot, Vector3.new(flowX, 0, flowZ))
				* CFrame.Angles(0, math.sin(streak.along * 0.08 + index) * 0.35, 0)
		end
		if streak.part.Color ~= color then
			streak.part.Color = color
		end
		parts[index] = streak.part
		places[index] = place
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Remembers on each part where it is without a flood, because parts can stream out and come back as new ones.
local LANDING = "Landing"
local nextLiftAt = 0

-- Lifts the bottom of the waterfall to the top of the flood. Otherwise it would fall on through the water.
local function liftWaterfall(floodY: number?)
	if os.clock() < nextLiftAt then
		return
	end
	nextLiftAt = os.clock() + LIFT_SECONDS
	local island = Workspace:FindFirstChild("Island")
	local waterfall = island and island:FindFirstChild("Waterfall")
	if waterfall == nil then
		return
	end
	local up = math.max((floodY or IslandConfig.seaLevel) - IslandConfig.seaLevel, 0)
	for _, name in { "Bottom", "Steam" } do
		local part = waterfall:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			if part:GetAttribute(LANDING) == nil then
				part:SetAttribute(LANDING, part.CFrame)
			end
			local place = (part:GetAttribute(LANDING) :: CFrame) + Vector3.yAxis * up
			if part.CFrame ~= place then
				part.CFrame = place
			end
		end
	end
end

RunService.Heartbeat:Connect(function(delta)
	local floodY = Weather.floodY()
	local camera = Workspace.CurrentCamera
	if camera then
		for _, water in waters do
			float(water, camera.CFrame.Position, delta, floodY)
		end
	end
	liftWaterfall(floodY)
end)
