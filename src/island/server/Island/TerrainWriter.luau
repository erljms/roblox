--!strict
-- Writes the island's ground, sea, river and cave into Roblox terrain.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Surface = require(ReplicatedStorage.Shared.Island.Surface)
local Voxels = require(ReplicatedStorage.Shared.Island.Voxels)

local TerrainWriter = {}

local WALL_HEIGHT = 600

local function materialValues(): { [string]: Enum.Material }
	local values: { [string]: Enum.Material } = { Air = Enum.Material.Air }
	for _, name in Surface.materials do
		values[name] = (Enum.Material :: any)[name]
	end
	return values
end

local function writeChunk(cornerX: number, cornerZ: number, materials: { [string]: Enum.Material })
	local terrain = Workspace.Terrain
	local blocks = Config.terrain.chunkBlocks
	local size = blocks * Voxels.BLOCK
	local chunk = Voxels.chunk(cornerX, cornerZ, blocks, materials)

	local region = Region3.new(
		Vector3.new(cornerX, chunk.bottomY, cornerZ),
		Vector3.new(cornerX + size, chunk.topY, cornerZ + size)
	)
	terrain:WriteVoxelChannels(region, Voxels.BLOCK, {
		SolidMaterial = chunk.material,
		SolidOccupancy = chunk.solid,
		LiquidOccupancy = chunk.liquid,
	})

	local waterDepth = chunk.waterTopY - chunk.topY
	if waterDepth > 0 then
		terrain:FillBlock(
			CFrame.new(cornerX + size / 2, chunk.topY + waterDepth / 2, cornerZ + size / 2),
			Vector3.new(size, waterDepth, size),
			Enum.Material.Water
		)
	end

	-- One big block for the rock underneath is much faster than writing it piece by piece.
	local depth = chunk.bottomY - Config.terrain.bottomY
	if depth > 0 then
		terrain:FillBlock(
			CFrame.new(cornerX + size / 2, chunk.bottomY - depth / 2, cornerZ + size / 2),
			Vector3.new(size, depth, size),
			Enum.Material.Rock
		)
	end
end

local function buildWalls(parent: Instance)
	local distance = Config.terrain.wallDistance
	for _, side in
		{
			Vector3.new(distance, 0, 0),
			Vector3.new(-distance, 0, 0),
			Vector3.new(0, 0, distance),
			Vector3.new(0, 0, -distance),
		}
	do
		local wall = Instance.new("Part")
		wall.Name = "EdgeWall"
		wall.Anchored = true
		wall.Transparency = 1
		wall.CanQuery = false
		wall.CanTouch = false
		wall.CastShadow = false
		-- Roblox parts can't be longer than 2,048 studs, so each side is two walls.
		wall.Size = Vector3.new(
			if side.X == 0 then distance else 4,
			WALL_HEIGHT,
			if side.Z == 0 then distance else 4
		)
		local halfWall = Vector3.new(side.Z, 0, side.X) / 2
		wall.Position = side + halfWall
		wall.Parent = parent

		local otherWall = wall:Clone()
		otherWall.Position = side - halfWall
		otherWall.Parent = parent
	end
end

-- Takes a few seconds, and pauses often so the server can keep answering players.
function TerrainWriter.build(parent: Instance)
	Workspace.Terrain:Clear()
	local materials = materialValues()
	for name, color in Config.terrain.colors do
		Workspace.Terrain:SetMaterialColor(
			materials[name],
			Color3.fromRGB(color[1], color[2], color[3])
		)
	end
	local halfSize = Config.terrain.halfSize
	local size = Config.terrain.chunkBlocks * Voxels.BLOCK

	local sliceStart = os.clock()
	for cornerX = -halfSize, halfSize - size, size do
		for cornerZ = -halfSize, halfSize - size, size do
			writeChunk(cornerX, cornerZ, materials)
			if os.clock() - sliceStart > Config.terrain.workSlice then
				task.wait()
				sliceStart = os.clock()
			end
		end
	end
	buildWalls(parent)
end

return TerrainWriter
