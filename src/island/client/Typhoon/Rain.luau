--!strict
-- Rain around the camera. Every drop first looks for what is below it, so it never rains through a roof.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Cave = require(Shared:WaitForChild("Island"):WaitForChild("Cave"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Weather = require(script.Parent:WaitForChild("Weather"))

type Drop = { part: BasePart, from: Vector3?, velocity: Vector3, length: number, passed: number }

local Rain = {}

local look = Config.look
local AWAY = CFrame.new(0, -500, 0)
local DROP_SIZE = Vector3.new(0.07, 0.07, 3.6)
local COLOR = Color3.fromRGB(196, 212, 224)
-- Share of the wind that a falling drop follows.
local WIND_SHARE = 0.6
local EYE_SHARE = 0.15

local random = Random.new()
local drops: { Drop } = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = false

local function makeDrops()
	local folder = Instance.new("Folder")
	folder.Name = "Rain"
	for _ = 1, if DeviceSpeed.isPhone() then look.phoneDrops else look.drops do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = COLOR
		part.Transparency = 0.55
		part.Size = DROP_SIZE
		part.CFrame = AWAY
		part.Parent = folder
		table.insert(drops, {
			part = part,
			from = nil,
			velocity = Vector3.zero,
			length = 0,
			passed = 0,
		})
	end
	folder.Parent = Workspace
end

local function startDrop(drop: Drop, camera: CFrame)
	local velocity = Vector3.new(0, -look.dropSpeed, 0) + Workspace.GlobalWind * WIND_SHARE
	local direction = velocity.Unit
	-- Mostly in front of the camera, where someone can see it.
	local middle = camera.Position + camera.LookVector * look.dropReach * 0.4
	local target = middle
		+ Vector3.new(
			random:NextNumber(-look.dropReach, look.dropReach),
			0,
			random:NextNumber(-look.dropReach, look.dropReach)
		)
	local from = target - direction * look.dropHeight
	local hit = Workspace:Raycast(from, direction * look.dropHeight * 2, params)
	drop.from = from
	drop.velocity = velocity
	drop.length = if hit then hit.Distance else look.dropHeight * 2
	-- Drops start spread out, instead of falling in sheets.
	drop.passed = random:NextNumber(0, 0.5) * drop.length
end

function Rain.start()
	makeDrops()
	local wasRaining = false
	RunService.Heartbeat:Connect(function(delta)
		local camera = Workspace.CurrentCamera
		local state = Weather.state()
		local isStorm = state == "Typhoon" or state == "Eye"
		local at = if camera then camera.CFrame.Position else Vector3.zero
		-- Drops start high up, which is inside the rock above the cave.
		local isRaining = camera ~= nil and isStorm and not Cave.contains(at.X, at.Y, at.Z)
		if not isRaining and not wasRaining then
			return
		end
		wasRaining = isRaining
		local character = Players.LocalPlayer.Character
		params.FilterDescendantsInstances = if character then { character } else {}

		local amount = if state == "Eye" then math.ceil(#drops * EYE_SHARE) else #drops
		local parts: { BasePart } = {}
		local places: { CFrame } = {}
		for index, drop in drops do
			local place = AWAY
			if isRaining and camera and index <= amount then
				drop.passed += drop.velocity.Magnitude * delta
				if drop.from == nil or drop.passed >= drop.length then
					startDrop(drop, camera.CFrame)
				end
				local from = drop.from :: Vector3
				local direction = drop.velocity.Unit
				place = CFrame.lookAlong(from + direction * drop.passed, direction)
			end
			parts[index] = drop.part
			places[index] = place
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return Rain
