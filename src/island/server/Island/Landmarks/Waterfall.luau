--!strict
-- The waterfall at the start of the river. Terrain water can't fall, so moving strands of water arc from
-- the stream at the top of the cliff into the pool, with foam where they land and tall rocks beside them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local PlantCopy = require(ReplicatedStorage.Shared.Island.PlantCopy)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)
local WaterPlants = require(ReplicatedStorage.Shared.Island.WaterPlants)
local PartMaker = require(script.Parent.PartMaker)
local PlantModels = require(script.Parent.Parent.PlantModels)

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

-- { distance from the pool toward the mountain, distance to the side, height above the ground }. Like the
-- stones in the river. They are solid, but the ones in the pool end far below the first ledge.
local STONES = {
	-- Beside the edge of the cliff.
	{ 34, -15, 6.5 },
	{ 35, 15, 7 },
	{ 42, -16, 4.5 },
	{ 43, 16, 5 },
	-- In the pool.
	{ 21, -13, 10 },
	{ 20, 13, 9.5 },
	{ 14, -19, 8.6 },
	{ 12, 20, 9 },
}
local STONE_KIND = "LargeStones"
-- How deep they sit in the ground.
local STONE_ROOTS = 0.8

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
		NumberSequenceKeypoint.new(0.15, 0.35),
		NumberSequenceKeypoint.new(0.5, 0.55),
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
	-- About 50 at a time, because big see-through ones on top of each other are slow to draw.
	steam.Rate = 12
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
		foam.TextureSpeed = 3.2 + strand % 2 * 0.8
		foam.Color = ColorSequence.new(FOAM)
		foam.Transparency = NumberSequence.new(0.3, 0)
		foam.ZOffset = 0.5
	end

	addMist(bottom, 10, 4, 9)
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

	local templates = PlantModels.build({ [STONE_KIND] = WaterPlants.models[STONE_KIND] })
	local template = templates:FindFirstChild(STONE_KIND) :: PVInstance
	for index, stone in STONES do
		local spot = poolCenter + uphill * stone[1] + sideways * stone[2]
		local ground = Shape.heightAt(spot.X, spot.Z) - STONE_ROOTS
		local place = CFrame.new(spot.X, ground, spot.Z) * CFrame.Angles(0, index * 1.9, 0)
		local scale = (stone[3] + STONE_ROOTS) / WaterPlants.stones[STONE_KIND].height
		PlantCopy.make(template, place, scale).Parent = model
	end
	templates:Destroy()
end

return Waterfall
