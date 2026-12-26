--!strict
-- The flames of the shop's campfire, and the steam when water goes over it.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NightFire = require(ReplicatedStorage.Shared.Island.NightFire)

local PartMaker = require(script.Parent.PartMaker)

local CampEffects = {}

local FIRE_COLOR = Color3.fromRGB(255, 140, 50)
local FIRE_EDGE = Color3.fromRGB(200, 60, 20)
local FIRE_LIGHT = Color3.fromRGB(255, 160, 90)
-- Comes with Roblox, so nothing has to be uploaded.
local STEAM_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local STEAM_COLOR = Color3.fromRGB(225, 225, 225)

function CampEffects.hide(part: Part)
	part.Transparency = 1
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
end

function CampEffects.addFire(parent: Instance, place: CFrame)
	local flames = PartMaker.make(
		"Flames",
		Vector3.one,
		place,
		Enum.Material.SmoothPlastic,
		FIRE_COLOR,
		parent
	)
	CampEffects.hide(flames)

	local fire = Instance.new("Fire")
	fire.Size = 8
	fire.Heat = 12
	fire.Color = FIRE_COLOR
	fire.SecondaryColor = FIRE_EDGE
	fire.Parent = flames

	local light = Instance.new("PointLight")
	light.Color = FIRE_LIGHT
	light.Brightness = 2.5
	light.Range = 40
	light.Parent = flames

	CollectionService:AddTag(flames, NightFire.TAG)
end

-- For the moment the merchant pours water on the fire. Turn it on to see it.
function CampEffects.addSteam(parent: Instance, place: CFrame): ParticleEmitter
	local source = PartMaker.make(
		"Steam",
		Vector3.one,
		place,
		Enum.Material.SmoothPlastic,
		STEAM_COLOR,
		parent
	)
	CampEffects.hide(source)
	local cloud = Instance.new("ParticleEmitter")
	cloud.Texture = STEAM_TEXTURE
	cloud.Color = ColorSequence.new(STEAM_COLOR)
	cloud.EmissionDirection = Enum.NormalId.Top
	cloud.Size = NumberSequence.new(2, 7)
	cloud.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.1, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	cloud.Lifetime = NumberRange.new(1.5, 3)
	cloud.Speed = NumberRange.new(4, 7)
	cloud.SpreadAngle = Vector2.new(20, 20)
	cloud.Rotation = NumberRange.new(0, 360)
	cloud.LightInfluence = 1
	cloud.Rate = 14
	cloud.Enabled = false
	cloud.Parent = source
	return cloud
end

return CampEffects
