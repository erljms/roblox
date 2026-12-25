--!strict
-- The waterfall at the start of the river. Terrain water can't fall, so moving strands of water arc from
-- the stream at the top of the cliff into the pool, with foam where they land and tall rocks beside them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)
local PartMaker = require(script.Parent.PartMaker)

local Waterfall = {}

-- Comes with Roblox, so nothing has to be uploaded.
local SOFT_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local WATER = Color3.fromRGB(112, 200, 212)
local FOAM = Color3.fromRGB(240, 250, 255)
local STONE = Color3.fromRGB(98, 76, 62)
local DARK_STONE = Color3.fromRGB(78, 60, 50)
-- The sunny tops of the tall rocks.
local WARM_STONE = Color3.fromRGB(122, 97, 78)

-- { degrees around the pool from the waterfall, width, height of the top }. Their sides are straight and
-- smooth, and the shortest is far too tall to jump on, so nobody can climb them.
local PILLARS = {
	{ -30, 9, 60 },
	{ 31, 10, 57 },
	{ -48, 10, 48 },
	{ 50, 9, 51 },
	{ -67, 9, 38 },
	{ 69, 10, 35 },
}
local PILLAR_DISTANCE = 30
local CAP_HEIGHT = 5
-- Height of the middle of the place that steam comes from, just above the water.
local STEAM_START = 1.5

-- { distance from the pool toward the mountain, distance to the side, size }
local CLIFF_BOULDERS = {
	{ 35, -14, 8 },
	{ 36, 14, 9 },
	{ 41, -15, 6 },
	{ 42, 15, 6 },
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
	beam.CurveSize0 = 9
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

-- A white cloud that rises from the river where the water lands.
local function addSteam(parent: Instance)
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = SOFT_TEXTURE
	steam.Color = ColorSequence.new(FOAM)
	steam.EmissionDirection = Enum.NormalId.Top
	steam.Size = NumberSequence.new(6, 18)
	steam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.45),
		NumberSequenceKeypoint.new(0.5, 0.65),
		NumberSequenceKeypoint.new(1, 1),
	})
	steam.Lifetime = NumberRange.new(3, 5)
	steam.Speed = NumberRange.new(3, 6)
	steam.SpreadAngle = Vector2.new(25, 25)
	steam.Rotation = NumberRange.new(0, 360)
	steam.RotSpeed = NumberRange.new(-15, 15)
	steam.LightInfluence = 1
	-- In front of the falling water instead of cut off by it.
	steam.ZOffset = 2
	-- About 90 at a time, because phones slow down on big see-through ones.
	steam.Rate = 22
	steam.Parent = parent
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

	-- A wide place on the water, so the steam comes up all along the bottom of the fall.
	local function anchorSteam(): Part
		local part = anchor(
			"Steam",
			poolCenter + uphill * (fall.bottomDistance - 2) + Vector3.new(0, STEAM_START, 0)
		)
		part.Size = Vector3.new(fall.width * 1.6, 1, 10)
		return part
	end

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

	addMist(bottom, 16, 4, 9)
	addSteam(anchorSteam())
	addMist(top, 3, 3, 2)

	for index, pillar in PILLARS do
		local width, topOfPillar = pillar[2], pillar[3]
		local direction = CFrame.Angles(0, math.rad(pillar[1]), 0) * uphill
		local spot = poolCenter + direction * PILLAR_DISTANCE
		local bottomY = Config.poolProfile[1][2] - 2
		local turn = CFrame.lookAlong(Vector3.zero, direction) * CFrame.Angles(0, index * 0.35, 0)
		local capBottom = topOfPillar - CAP_HEIGHT
		PartMaker.make(
			"Pillar",
			Vector3.new(width, capBottom - bottomY, width),
			CFrame.new(spot + Vector3.new(0, (capBottom + bottomY) / 2, 0)) * turn,
			Enum.Material.Slate,
			if index % 2 == 0 then STONE else DARK_STONE,
			model
		)
		-- Same width, or its edge would be something to stand on.
		PartMaker.make(
			"PillarTop",
			Vector3.new(width, CAP_HEIGHT, width),
			CFrame.new(spot + Vector3.new(0, capBottom + CAP_HEIGHT / 2, 0)) * turn,
			Enum.Material.Slate,
			WARM_STONE,
			model
		)
	end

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
