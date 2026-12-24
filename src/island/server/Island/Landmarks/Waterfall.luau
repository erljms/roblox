--!strict
-- The waterfall at the start of the river. Terrain water can't fall, so moving strands of water arc from
-- the stream at the top of the cliff into the pool, with mist where they land.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)
local PartMaker = require(script.Parent.PartMaker)

local Waterfall = {}

-- Comes with Roblox, so nothing has to be uploaded.
local SOFT_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local WATER = Color3.fromRGB(140, 195, 215)
local FOAM = Color3.fromRGB(240, 250, 255)
local STONE = Color3.fromRGB(105, 105, 108)

-- { distance from the pool toward the mountain, distance to the side, size }
local CLIFF_BOULDERS = {
	{ 49, -13, 8 },
	{ 50, 13, 9 },
	{ 54, -15, 6 },
	{ 55, 15, 6 },
}

-- Tall stones that stand on the bottom of the pool and stick out of the water.
local POOL_BOULDERS = {
	{ 21, -13, 8 },
	{ 20, 13, 7 },
	{ 14, -19, 5 },
	{ 12, 20, 6 },
}

local function addStrand(top: Attachment, bottom: Attachment, width: number, drop: number): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0 = top
	beam.Attachment1 = bottom
	-- Leaves the cliff sideways and lands straight down.
	beam.CurveSize0 = 14
	beam.CurveSize1 = drop * 0.6
	beam.Width0 = width * 0.8
	beam.Width1 = width * 1.4
	beam.Segments = 16
	-- Facing the camera makes each strand look round instead of like a flat sheet.
	beam.FaceCamera = true
	beam.LightInfluence = 1
	beam.Parent = top
	return beam
end

local function addMist(parent: Instance, rate: number, size: number, speed: number)
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = SOFT_TEXTURE
	mist.Color = ColorSequence.new(FOAM)
	mist.Size = NumberSequence.new(size, size * 2)
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.Lifetime = NumberRange.new(1, 2.5)
	mist.Speed = NumberRange.new(speed * 0.5, speed)
	mist.SpreadAngle = Vector2.new(60, 60)
	mist.Rotation = NumberRange.new(0, 360)
	mist.LightInfluence = 1
	-- Few particles, because phones slow down on big see-through ones.
	mist.Rate = rate
	mist.Parent = parent
end

function Waterfall.build(parent: Instance)
	local model = PartMaker.model("Waterfall", parent)
	-- Keeps the top and bottom together on phones, since each strand needs both.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

	local fall = Config.waterfall
	local pool = Config.river.path[1]
	local poolCenter = Vector3.new(pool.x, 0, pool.z)
	-- The stream shows where the cliff opens.
	local lip = Config.stream.path[1]
	local uphill = Vector3.new(lip.x - pool.x, 0, lip.z - pool.z).Unit
	local sideways = uphill:Cross(Vector3.yAxis)

	local function anchor(name: string, position: Vector3): Part
		local part = PartMaker.make(
			name,
			Vector3.new(fall.width, 1, 1),
			CFrame.lookAlong(position, uphill),
			Enum.Material.SmoothPlastic,
			WATER,
			model
		)
		part.Transparency = 1
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		return part
	end

	local topY = Config.stream.waterY - 0.6
	local top = anchor("Top", poolCenter + uphill * fall.topDistance + Vector3.new(0, topY, 0))
	local bottom = anchor("Bottom", poolCenter + uphill * fall.bottomDistance)

	local strandWidth = fall.width / fall.strands
	for strand = 1, fall.strands do
		local side = (strand - (fall.strands + 1) / 2) * strandWidth
		-- Uneven landing distances, so the bottom isn't a straight line.
		local forward = math.sin(strand * 2.3) * 2

		local topPoint = Instance.new("Attachment")
		topPoint.Parent = top
		topPoint.WorldCFrame =
			CFrame.fromMatrix(top.Position + sideways * side, -uphill, Vector3.yAxis)

		local bottomPoint = Instance.new("Attachment")
		bottomPoint.Parent = bottom
		bottomPoint.WorldCFrame = CFrame.fromMatrix(
			bottom.Position + sideways * side * 1.3 + uphill * forward,
			-Vector3.yAxis,
			-uphill
		)

		local water = addStrand(topPoint, bottomPoint, strandWidth * 1.7, topY)
		water.Color = ColorSequence.new(WATER, FOAM)
		water.Transparency = NumberSequence.new(0.35, 0.2)

		local foam = addStrand(topPoint, bottomPoint, strandWidth * 2.4, topY)
		foam.Texture = SOFT_TEXTURE
		foam.TextureMode = Enum.TextureMode.Wrap
		foam.TextureLength = 14 + strand % 3 * 5
		foam.TextureSpeed = 1.6 + strand % 2 * 0.5
		foam.Color = ColorSequence.new(FOAM)
		foam.Transparency = NumberSequence.new(0.3, 0)
		foam.ZOffset = 0.5
	end

	addMist(bottom, 14, 7, 7)
	addMist(top, 3, 3, 2)

	local function addBoulder(boulder: { number }, bottomY: number, height: number, turn: CFrame)
		local spot = poolCenter + uphill * boulder[1] + sideways * boulder[2]
		PartMaker.make(
			"Boulder",
			Vector3.new(boulder[3], height, boulder[3] * 1.1),
			CFrame.new(spot + Vector3.new(0, bottomY + height / 2, 0)) * turn,
			Enum.Material.Slate,
			STONE,
			model
		)
	end

	for index, boulder in CLIFF_BOULDERS do
		local spot = poolCenter + uphill * boulder[1] + sideways * boulder[2]
		local height = boulder[3] * 0.8
		addBoulder(
			boulder,
			Shape.heightAt(spot.X, spot.Z) - height * 0.5,
			height,
			CFrame.Angles(index * 0.2, index * 1.9, index * 0.15)
		)
	end
	for index, boulder in POOL_BOULDERS do
		local spot = poolCenter + uphill * boulder[1] + sideways * boulder[2]
		local bottomY = Shape.heightAt(spot.X, spot.Z) - 2
		addBoulder(
			boulder,
			bottomY,
			Config.seaLevel + boulder[3] * 0.5 - bottomY,
			CFrame.Angles(0.15, index * 1.3, -0.12)
		)
	end
end

return Waterfall
