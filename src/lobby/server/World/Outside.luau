--!strict
-- What players see around the court: grass, hills, pine trees and a gray sky. Nobody can go there.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CutShapes = require(ReplicatedStorage.Shared.Island.CutShapes)
local NumberStream = require(ReplicatedStorage.Shared.Island.NumberStream)
local CourtPlan = require(ReplicatedStorage.Shared.Lobby.CourtPlan)
local Parts = require(script.Parent.Parts)

local Outside = {}

-- The same trees every time.
local TREE_SEED = 27
-- Terrain comes in blocks of 4 and bulges a bit, so it has to stay well below the floor.
local GROUND_TOP = -4
local GROUND_SIZE = 720
-- { x, z, radius, how far its middle is below the ground }
local HILLS = {
	{ -220, -250, 150, 84 },
	{ -60, -330, 190, 96 },
	{ 130, -290, 170, 104 },
	{ 280, -180, 150, 90 },
	{ 290, 40, 140, 96 },
	{ -290, -40, 150, 90 },
	{ -240, 180, 140, 90 },
	{ 0, 270, 160, 108 },
	{ 220, 210, 140, 92 },
}

local BARK = Color3.fromRGB(96, 70, 52)
local GREENS =
	{ Color3.fromRGB(48, 88, 56), Color3.fromRGB(62, 104, 58), Color3.fromRGB(42, 78, 58) }
-- { width, height, height of its bottom }, at size 1.
local LAYERS = { { 13, 10, 5 }, { 10.5, 9, 10.5 }, { 8, 8, 15.5 }, { 5, 7, 20 } }

local function buildGround()
	local terrain = Workspace.Terrain
	terrain:FillBlock(
		CFrame.new(0, GROUND_TOP - 8, 0),
		Vector3.new(GROUND_SIZE, 16, GROUND_SIZE),
		Enum.Material.Grass
	)
	for _, hill in HILLS do
		terrain:FillBall(
			Vector3.new(hill[1], GROUND_TOP - hill[4], hill[2]),
			hill[3],
			Enum.Material.Grass
		)
	end
	-- Plain earth grows no blades.
	local bare = CourtPlan.bareGround()
	terrain:FillBlock(
		CFrame.new((bare.left + bare.right) / 2, GROUND_TOP - 8, (bare.back + bare.front) / 2),
		Vector3.new(bare.right - bare.left, 16, bare.front - bare.back),
		Enum.Material.Ground
	)
end

-- How high the ground is there, from the same numbers that made it.
local function groundAt(x: number, z: number): number
	local height = GROUND_TOP
	for _, hill in HILLS do
		local left = hill[3] ^ 2 - (x - hill[1]) ^ 2 - (z - hill[2]) ^ 2
		if left > 0 then
			height = math.max(height, GROUND_TOP - hill[4] + math.sqrt(left))
		end
	end
	return height
end

-- Roblox has no cone, so one is cut from a block. All trees are copies of it.
local function makeCone(parent: Instance): BasePart
	local size = 10
	local block =
		Parts.make("Needles", Vector3.one * size, CFrame.new(0, -60, 0), GREENS[1], parent)
	block.Material = Enum.Material.Grass
	local cutters: { BasePart } = {}
	for _, plane in CutShapes.planes("Cone", size, size, size) or {} do
		local cutter = block:Clone()
		cutter.Size = Vector3.one * 3 * size
		cutter.CFrame = block.CFrame
			* CFrame.Angles(0, math.rad(plane.yaw), 0)
			* CFrame.Angles(math.rad(plane.up), 0, 0)
			* CFrame.new(0, 0, -plane.distance - 1.5 * size)
		cutter.Parent = parent
		table.insert(cutters, cutter)
	end
	local ok, result = pcall(function()
		return block:SubtractAsync(
			cutters,
			Enum.CollisionFidelity.Box,
			Enum.RenderFidelity.Automatic
		)
	end)
	for _, cutter in cutters do
		cutter:Destroy()
	end
	if not ok then
		-- The trees then have square layers, which is better than none.
		warn(`Could not cut a cone for the lobby's trees: {result}`)
		return block
	end
	block:Destroy()
	local cone = result :: PartOperation
	cone.UsePartColor = true
	cone.Anchored = true
	cone.CanCollide = false
	cone.CanQuery = false
	cone.CanTouch = false
	cone.CastShadow = false
	return cone
end

local function buildTrees()
	local trees = Instance.new("Model")
	trees.Name = "Trees"
	trees.Parent = Workspace
	local cone = makeCone(trees)
	for index, tree in CourtPlan.trees(NumberStream.new(TREE_SEED)) do
		local size = tree.size
		local foot = Vector3.new(tree.x, groundAt(tree.x, tree.z) - 1, tree.z)
		Parts.disc(
			"Trunk",
			1.8 * size,
			10 * size,
			foot + Vector3.new(0, 5 * size, 0),
			BARK,
			trees,
			{ material = Enum.Material.Wood }
		)
		for layer, shape in LAYERS do
			local needles = cone:Clone()
			needles.Size = Vector3.new(shape[1], shape[2], shape[1]) * size
			needles.Color = GREENS[(index + layer) % #GREENS + 1]
			needles.CFrame = CFrame.new(foot + Vector3.new(0, (shape[3] + shape[2] / 2) * size, 0))
				* CFrame.Angles(0, index + layer, 0)
			needles.Parent = trees
		end
	end
	cone:Destroy()
end

local function setSky()
	Lighting.ClockTime = 15
	Lighting.Brightness = 1.6
	Lighting.Ambient = Color3.fromRGB(162, 158, 154)
	Lighting.OutdoorAmbient = Color3.fromRGB(138, 144, 150)
	Lighting.GlobalShadows = true

	local air = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	air.Density = 0.36
	air.Offset = 0.1
	air.Color = Color3.fromRGB(176, 190, 200)
	air.Decay = Color3.fromRGB(120, 134, 146)
	air.Haze = 2.2
	air.Glare = 0
	air.Parent = Lighting

	local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.92
	clouds.Density = 0.8
	clouds.Color = Color3.fromRGB(150, 158, 166)
	clouds.Parent = Workspace.Terrain
end

function Outside.build()
	setSky()
	buildGround()
	-- Cutting takes a moment, and players can already walk around.
	task.spawn(buildTrees)
end

return Outside
