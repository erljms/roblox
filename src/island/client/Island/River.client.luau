--!strict
-- White streaks of foam that float down the river near the camera, so the water looks like it flows. They
-- exist only on this player's screen.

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

local random = Random.new()
local riverLength = RiverFlow.length()

local folder = Instance.new("Folder")
folder.Name = "RiverFoam"
folder.Parent = Workspace

local streaks: { Streak } = {}
for _ = 1, if DeviceSpeed.isPhone() then river.phoneStreaks else river.streaks do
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
	part.CFrame = CFrame.new(0, -400, 0)
	part.Parent = folder
	table.insert(streaks, {
		part = part,
		along = random:NextNumber(0, 2 * river.reach),
		side = random:NextNumber(-river.halfWidth, river.halfWidth),
		speed = river.speed * random:NextNumber(0.75, 1.25),
	})
end

local wasNear = false

RunService.Heartbeat:Connect(function(delta)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local position = camera.CFrame.Position
	local isNear = Shape.distanceToRiver(position.X, position.Z) < river.tooFar
	if not isNear and not wasNear then
		return
	end
	wasNear = isNear

	local start = RiverFlow.nearest(position.X, position.Z) - river.reach
	local parts: { BasePart } = {}
	local places: { CFrame } = {}
	for index, streak in streaks do
		streak.along += streak.speed * delta
		-- Keeps the streaks in the stretch of river around the camera.
		local ahead = (streak.along - start) % (2 * river.reach)
		streak.along = start + ahead

		local place = CFrame.new(0, -400, 0)
		if isNear and streak.along > 0 and streak.along < riverLength then
			local x, z, flowX, flowZ = RiverFlow.pointAt(streak.along, streak.side)
			local toEnd = math.min(ahead, 2 * river.reach - ahead)
			local sink = SINK_DEPTH * (1 - math.clamp(toEnd / FADE, 0, 1))
			local spot = Vector3.new(x, IslandConfig.seaLevel + FLOAT_HEIGHT - sink, z)
			place = CFrame.lookAlong(spot, Vector3.new(flowX, 0, flowZ))
				* CFrame.Angles(0, math.sin(streak.along * 0.08 + index) * 0.35, 0)
		end
		parts[index] = streak.part
		places[index] = place
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end)
