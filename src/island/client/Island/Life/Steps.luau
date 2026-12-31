--!strict
-- Dust behind players who run over sand and bare soil, and drops when they run through shallow water.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Life")).steps
local Island = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Shape = require(Shared:WaitForChild("Island"):WaitForChild("Shape"))
local Weather = require(script.Parent.Parent.Parent:WaitForChild("Typhoon"):WaitForChild("Weather"))
local Stage = require(script.Parent:WaitForChild("Stage"))

type Feet = { root: BasePart, dust: ParticleEmitter, drops: ParticleEmitter }

local Steps = {}

-- Comes with Roblox, so nothing has to be uploaded.
local TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local FEET = CFrame.new(0, -2.8, 0.4)
local DROPS_COLOR = Color3.fromRGB(230, 245, 248)
local DUST_COLORS = {
	[Enum.Material.Sand] = Color3.fromRGB(230, 212, 172),
	[Enum.Material.Ground] = Color3.fromRGB(176, 150, 114),
}
-- Wetter soil than this makes no dust, from 0 to 1.
local DRY = 0.1

local feet: { [Player]: Feet } = {}
local nextCheck = 0

local function makeEmitter(place: Attachment, color: Color3): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = TEXTURE
	emitter.Color = ColorSequence.new(color)
	emitter.LightInfluence = 1
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Enabled = false
	emitter.Parent = place
	return emitter
end

-- Characters come and go, and everything below disappears together with them.
local function feetOf(player: Player, root: BasePart): Feet
	local known = feet[player]
	if known and known.root == root then
		return known
	end
	local place = Instance.new("Attachment")
	place.Name = "Steps"
	place.CFrame = FEET
	place.Parent = root

	local dust = makeEmitter(place, DROPS_COLOR)
	dust.Size = NumberSequence.new(0.5, 1.7)
	dust.Transparency = NumberSequence.new(0.55, 1)
	dust.Lifetime = NumberRange.new(0.4, 0.8)
	dust.Speed = NumberRange.new(0.6, 1.8)
	dust.SpreadAngle = Vector2.new(60, 60)
	dust.Rotation = NumberRange.new(0, 360)
	dust.Rate = Config.dustRate

	local drops = makeEmitter(place, DROPS_COLOR)
	drops.Size = NumberSequence.new(0.3, 0.1)
	drops.Transparency = NumberSequence.new(0.1, 0.7)
	drops.Lifetime = NumberRange.new(0.3, 0.55)
	drops.Speed = NumberRange.new(6, 10)
	drops.Acceleration = Vector3.new(0, -36, 0)
	drops.SpreadAngle = Vector2.new(42, 42)
	drops.Rate = Config.splashRate

	local made = { root = root, dust = dust, drops = drops }
	feet[player] = made
	return made
end

-- How high the water is above the ground here, or 0.
local function waterDepth(position: Vector3): number
	local ground = Shape.heightAt(position.X, position.Z)
	-- Indoors and in the cave, the ground is somewhere else.
	if math.abs(position.Y - 3 - ground) > 3 then
		return 0
	end
	local level = Shape.waterLevelAt(position.X, position.Z, ground)
	return math.max(level, Weather.floodY() or Island.seaLevel) - ground
end

local function check(player: Player, camera: Vector3)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root == nil or humanoid == nil or not root:IsA("BasePart") then
		return
	end
	local known = feet[player]
	if (root.Position - camera).Magnitude > Config.distance then
		if known and known.root == root then
			known.dust.Enabled = false
			known.drops.Enabled = false
		end
		return
	end
	local made = feetOf(player, root)
	local speed = root.AssemblyLinearVelocity
	local isRunning = Vector2.new(speed.X, speed.Z).Magnitude > Config.slowest
		and humanoid.FloorMaterial ~= Enum.Material.Air
	local depth = if isRunning then waterDepth(root.Position) else 0
	local color = DUST_COLORS[humanoid.FloorMaterial]
	if color and made.dust.Color.Keypoints[1].Value ~= color then
		made.dust.Color = ColorSequence.new(color)
	end
	made.dust.Enabled = isRunning and depth <= 0 and color ~= nil and Weather.wetness() < DRY
	made.drops.Enabled = isRunning and depth > 0 and depth < Config.deepest
end

function Steps.start()
	Players.PlayerRemoving:Connect(function(player)
		feet[player] = nil
	end)
end

function Steps.update(now: number, _delta: number, camera: Vector3)
	if now < nextCheck then
		return
	end
	nextCheck = now + Config.checkSeconds
	for _, player in Players:GetPlayers() do
		check(player, camera)
	end
end

function Steps.look(_camera: Vector3) end

return Steps
