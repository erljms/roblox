--!strict
-- Rain around the camera: thin and almost straight in weaker typhoons, heavy and slanted in a thunderstorm. Every
-- drop first looks for what is below it, so it never rains through a roof.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Cave = require(Shared:WaitForChild("Island"):WaitForChild("Cave"))
local GraphicsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Graphics"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local PictureRain = require(script.Parent:WaitForChild("PictureRain"))
local Splashes = require(script.Parent:WaitForChild("Splashes"))
local Weather = require(script.Parent:WaitForChild("Weather"))

type Drop = {
	part: BasePart,
	from: Vector3?,
	velocity: Vector3,
	length: number,
	passed: number,
	-- What it lands on, or nil when it falls past everything.
	hit: RaycastResult?,
}

local Rain = {}

local look = Config.look
local AWAY = CFrame.new(0, -500, 0)
local THIN = Vector3.new(0.045, 0.045, 3)
local HEAVY = Vector3.new(0.075, 0.075, 5)
local PALE = Color3.fromRGB(206, 216, 224)
local BLUE = Color3.fromRGB(176, 188, 226)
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
		part.Color = PALE
		part.Transparency = 0.55
		part.Size = THIN
		part.CFrame = AWAY
		part.Parent = folder
		table.insert(drops, {
			part = part,
			from = nil,
			velocity = Vector3.zero,
			length = 0,
			passed = 0,
			hit = nil,
		})
	end
	folder.Parent = Workspace
end

local function startDrop(drop: Drop, camera: CFrame)
	local thunder = Weather.thunder()
	local slant = look.rainSlant + (look.thunderSlant - look.rainSlant) * thunder
	local velocity = Vector3.new(0, -look.dropSpeed, 0) + Workspace.GlobalWind * slant
	-- Each drop changes when it starts again, so the rain turns into a storm bit by bit.
	local size = THIN:Lerp(HEAVY, thunder)
	if drop.part.Size ~= size then
		drop.part.Size = size
		drop.part.Color = PALE:Lerp(BLUE, thunder)
	end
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
	drop.hit = hit
	drop.velocity = velocity
	drop.length = if hit then hit.Distance else look.dropHeight * 2
	-- Drops start spread out, instead of falling in sheets.
	drop.passed = random:NextNumber(0, 0.5) * drop.length
end

function Rain.start()
	makeDrops()
	Splashes.start()
	PictureRain.start()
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
		if not isRaining then
			-- Or a drop would land where the camera was before.
			for _, drop in drops do
				drop.from = nil
			end
		end
		local character = Players.LocalPlayer.Character
		params.FilterDescendantsInstances = if character then { character } else {}

		local share = Weather.bySignal(look.rainDrops)
		share *= Graphics.share(GraphicsConfig.low.rain)
		local amount = math.ceil(#drops * (if state == "Eye" then EYE_SHARE else share))
		local parts: { BasePart } = {}
		local places: { CFrame } = {}
		for index, drop in drops do
			local place = AWAY
			if isRaining and camera and index <= amount then
				drop.passed += drop.velocity.Magnitude * delta
				if drop.from == nil or drop.passed >= drop.length then
					if drop.from and drop.hit then
						Splashes.land(drop.hit)
					end
					startDrop(drop, camera.CFrame)
				end
				local from = drop.from :: Vector3
				local direction = drop.velocity.Unit
				-- Under pictures the drops still fall, but only their splashes show.
				if not PictureRain.isShown() then
					place = CFrame.lookAlong(from + direction * drop.passed, direction)
				end
			end
			parts[index] = drop.part
			places[index] = place
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return Rain
