--!strict
-- The waterfall at the start of the river. Terrain water can't run down a cliff, so it is made of thin
-- see-through sheets that follow the rock, with spray at the bottom.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)
local PartMaker = require(script.Parent.PartMaker)

local Waterfall = {}

local WATER = Color3.fromRGB(150, 205, 225)
local WIDTH = 18
local THICKNESS = 1.5
-- Distances from the middle of the pool where the sheets start and end, and how long each one is.
local FROM, TO, STEP = 16, 48, 4

function Waterfall.build(parent: Instance)
	local model = PartMaker.model("Waterfall", parent)
	local pool = Config.river.path[1]
	local poolCenter = Vector3.new(pool.x, 0, pool.z)
	local uphill = Vector3.new(Config.mountain.x - pool.x, 0, Config.mountain.z - pool.z).Unit

	local function onRock(distance: number): Vector3
		local point = poolCenter + uphill * distance
		local height = math.max(Shape.heightAt(point.X, point.Z), Config.seaLevel - 1)
		-- Real terrain is a little rounder than the math, so stay clear of it.
		return point + Vector3.new(0, height + 1.5, 0) - uphill * 1.5
	end

	for distance = FROM, TO - STEP, STEP do
		local bottom, top = onRock(distance), onRock(distance + STEP)
		local sheet = PartMaker.make(
			"FallingWater",
			Vector3.new(WIDTH, THICKNESS, (top - bottom).Magnitude + 1),
			CFrame.lookAt((bottom + top) / 2, top),
			Enum.Material.Glass,
			WATER,
			model
		)
		sheet.Transparency = 0.35
		sheet.CanCollide = false
		sheet.CanQuery = false
		sheet.CastShadow = false
	end

	local mist = PartMaker.make(
		"Mist",
		Vector3.new(WIDTH, 1, 8),
		CFrame.lookAlong(poolCenter + uphill * FROM + Vector3.new(0, 1, 0), uphill),
		Enum.Material.SmoothPlastic,
		WATER,
		model
	)
	mist.Transparency = 1
	mist.CanCollide = false
	mist.CanQuery = false

	local spray = Instance.new("ParticleEmitter")
	spray.Color = ColorSequence.new(Color3.new(1, 1, 1))
	spray.Size = NumberSequence.new(3, 7)
	spray.Transparency = NumberSequence.new(0.7, 1)
	spray.Lifetime = NumberRange.new(1, 2)
	spray.Speed = NumberRange.new(3, 6)
	spray.SpreadAngle = Vector2.new(40, 40)
	-- Few particles, because phones slow down on big see-through ones.
	spray.Rate = 12
	spray.Parent = mist
end

return Waterfall
