--!strict
-- One short burst of sparkles when someone picks the carnation. Until then nothing on the flower shines, so players
-- have to spot it by its color.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local GraphicsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Graphics"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local Messages = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))

local RareSparkle = {}

local GOLD = Color3.fromRGB(255, 226, 130)
local BLUE = Color3.fromRGB(150, 200, 255)

-- `target` is what a player just picked. Does nothing for anything but the carnation.
function RareSparkle.burst(target: BasePart)
	local rule = Config.carnation
	if target:GetAttribute(Messages.spotKind) ~= rule.item then
		return
	end
	-- In the ground and not in the flower, because the flower is gone a moment later.
	local spot = Instance.new("Attachment")
	spot.Name = "RareSparkle"
	spot.Parent = Workspace.Terrain
	spot.WorldPosition = target.Position

	-- Without a texture of its own it shows Roblox's sparkle.
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Enabled = false
	sparkles.Color = ColorSequence.new(GOLD, BLUE)
	-- More than this melts them together into one white glow.
	sparkles.LightEmission = 0.5
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.2, rule.sparkleSize),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Lifetime = NumberRange.new(rule.sparkleSeconds / 2, rule.sparkleSeconds)
	sparkles.Speed = NumberRange.new(rule.sparkleSpeed / 2, rule.sparkleSpeed)
	sparkles.SpreadAngle = Vector2.new(80, 80)
	sparkles.Rotation = NumberRange.new(0, 360)
	sparkles.Parent = spot
	sparkles:Emit(math.ceil(rule.sparkles * Graphics.share(GraphicsConfig.low.sparkles)))
	Debris:AddItem(spot, rule.sparkleSeconds)
end

return RareSparkle
