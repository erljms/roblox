--!strict
-- Sparkles above the carnation, so players notice from a distance that it is something rare. Trees and hills still
-- hide it, and nobody sees it from across the island.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Carnation = require(Shared:WaitForChild("Island"):WaitForChild("Carnation"))
local GraphicsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Graphics"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local Look = require(Shared:WaitForChild("Config"):WaitForChild("Scenery"))

local rule = Look.carnation
local CHECK_SECONDS = 0.5
local GOLD = Color3.fromRGB(255, 226, 130)
local BLUE = Color3.fromRGB(150, 200, 255)
local SECONDS = NumberRange.new(1.4, 2.2)

local function makeSparkles(): ParticleEmitter
	-- Without a texture of its own it shows Roblox's sparkle.
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Color = ColorSequence.new(GOLD, BLUE)
	sparkles.LightEmission = 1
	sparkles.LightInfluence = 0
	-- Large enough to still see from far away.
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 1.8),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Lifetime = SECONDS
	sparkles.Speed = NumberRange.new(rule.sparkleRise / SECONDS.Max)
	sparkles.SpreadAngle = Vector2.new(35, 35)
	sparkles.Rotation = NumberRange.new(0, 360)
	sparkles.RotSpeed = NumberRange.new(-60, 60)
	sparkles.Enabled = false
	return sparkles
end

local function show(instance: Instance)
	local flower = instance :: PVInstance
	-- In the ground and not in the flower, because the flower shakes when someone picks it.
	local spot = Instance.new("Attachment")
	spot.Name = "RareFlowerGlow"
	spot.Parent = Workspace.Terrain
	local position = flower:GetPivot().Position + Vector3.yAxis * rule.sparkleHeight
	spot.WorldPosition = position
	local sparkles = makeSparkles()
	sparkles.Parent = spot

	while flower:IsDescendantOf(Workspace) do
		local camera = Workspace.CurrentCamera
		sparkles.Rate = rule.sparkles * Graphics.share(GraphicsConfig.low.sparkles)
		sparkles.Enabled = camera ~= nil
			and (camera.CFrame.Position - position).Magnitude < rule.sparkleDistance
		task.wait(CHECK_SECONDS)
	end
	sparkles.Enabled = false
	-- Those already in the air fade first.
	task.wait(SECONDS.Max)
	spot:Destroy()
end

CollectionService:GetInstanceAddedSignal(Carnation.tag):Connect(show)
for _, flower in CollectionService:GetTagged(Carnation.tag) do
	task.spawn(show, flower)
end
