--!strict
-- Fills the iron cave with real water during typhoons, one layer of terrain blocks at a time. The flood on the
-- rest of the island is made on each player's screen, because it is far too big for that.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Typhoon)
local Cave = require(ReplicatedStorage.Shared.Island.Cave)
local Island = require(ReplicatedStorage.Shared.Config.Island)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)
local Voxels = require(ReplicatedStorage.Shared.Island.Voxels)

local Clock = require(script.Parent.Clock)

local CaveWater = {}

local BLOCK = Voxels.BLOCK
-- Also blocks that are partly rock, or there would be air along the walls.
local WALL = BLOCK / 2
local UPDATE_SECONDS = 0.5

local lowX, highX, lowZ, highZ = math.huge, -math.huge, math.huge, -math.huge
for _, point in Island.cave.points do
	lowX = math.min(lowX, point.x - point.radius)
	highX = math.max(highX, point.x + point.radius)
	lowZ = math.min(lowZ, point.z - point.radius)
	highZ = math.max(highZ, point.z + point.radius)
end
local function down(value: number): number
	return math.floor(value / BLOCK) * BLOCK
end
local corner = Vector3.new(down(lowX), down(Config.cave.bottomY), down(lowZ))
local countX = math.ceil((highX - corner.X) / BLOCK)
local countZ = math.ceil((highZ - corner.Z) / BLOCK)
local layers = math.ceil((Config.cave.topY - corner.Y) / BLOCK)

-- How many layers have water.
local filled = 0

local function writeLayer(layer: number, isWater: boolean)
	local bottom = corner + Vector3.new(0, (layer - 1) * BLOCK, 0)
	local middleY = bottom.Y + BLOCK / 2
	local liquid: { { { number } } } = {}
	for i = 1, countX do
		local row = table.create(countZ, 0)
		for k = 1, countZ do
			local x = corner.X + (i - 0.5) * BLOCK
			local z = corner.Z + (k - 0.5) * BLOCK
			-- Not in the open air in front of the entrance.
			local isInside = Cave.distanceTo(x, middleY, z) < WALL
				and middleY < Shape.heightAt(x, z)
			if isWater and isInside then
				row[k] = 1
			end
		end
		liquid[i] = { row }
	end
	Workspace.Terrain:WriteVoxelChannels(
		Region3.new(bottom, bottom + Vector3.new(countX, 1, countZ) * BLOCK),
		BLOCK,
		{ LiquidOccupancy = liquid }
	)
end

function CaveWater.start()
	task.spawn(function()
		while true do
			local level = Clock.caveWater()
			local target = if level
				then math.clamp(math.round((level.y - corner.Y) / BLOCK), 0, layers)
				else 0
			while filled ~= target do
				if filled < target then
					filled += 1
					writeLayer(filled, true)
				else
					writeLayer(filled, false)
					filled -= 1
				end
				task.wait()
			end
			task.wait(UPDATE_SECONDS)
		end
	end)
end

return CaveWater
