--!strict
-- White streaks of foam that float down the river and the stream above the waterfall, near the camera, so the water looks
-- like it flows. They exist only on this player's screen.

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

type Streak = { part: BasePart, along: number, side: number, speed: number }

local river = Config.river
local FOAM = Color3.fromRGB(246, 252, 250)
local FLOAT_HEIGHT = 0.05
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

local function float(water: Water, position: Vector3, delta: number)
	local isNear = Shape.distanceToPath(water.path, position.X, position.Z) < river.tooFar
	if not isNear and not wasNear[water] then
		return
	end
	wasNear[water] = isNear

	local start = RiverFlow.nearest(water.path, position.X, position.Z) - water.reach
	local parts: { BasePart } = {}
	local places: { CFrame } = {}
	for index, streak in water.streaks do
		streak.along += streak.speed * delta
		-- Keeps the streaks in the stretch of water around the camera.
		local ahead = (streak.along - start) % (2 * water.reach)
		streak.along = start + ahead

		local place = HIDDEN
		if isNear and streak.along > water.from and streak.along < water.to then
			local x, z, flowX, flowZ = RiverFlow.pointAt(water.path, streak.along, streak.side)
			local toEnd = math.min(
				ahead,
				2 * water.reach - ahead,
				streak.along - water.from,
				water.to - streak.along
			)
			local sink = SINK_DEPTH * (1 - math.clamp(toEnd / FADE, 0, 1))
			local spot = Vector3.new(x, water.y + FLOAT_HEIGHT - sink, z)
			place = CFrame.lookAlong(spot, Vector3.new(flowX, 0, flowZ))
				* CFrame.Angles(0, math.sin(streak.along * 0.08 + index) * 0.35, 0)
		end
		parts[index] = streak.part
		places[index] = place
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

RunService.Heartbeat:Connect(function(delta)
	local camera = Workspace.CurrentCamera
	if camera then
		for _, water in waters do
			float(water, camera.CFrame.Position, delta)
		end
	end
end)
