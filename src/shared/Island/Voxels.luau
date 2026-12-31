--!strict
--!native
-- Turns the island's shape into terrain blocks, one square chunk at a time. Kept apart from the code
-- that writes them into Roblox so tests can check the blocks.

local Config = require("../Config/Island")
local Cave = require("./Cave")
local Shape = require("./Shape")
local Surface = require("./Surface")

export type Grid = { { { any } } }
export type Chunk = {
	-- Height of the lowest and highest edge of the blocks. Everything under bottomY is solid rock.
	bottomY: number,
	topY: number,
	-- Everything from topY up to this height is water. The same as topY where there is no deep sea.
	waterTopY: number,
	-- Indexed [x][y][z], like Terrain:WriteVoxelChannels wants.
	material: Grid,
	solid: Grid,
	liquid: Grid,
}

local Voxels = {}

-- Roblox terrain only works in blocks of this size.
Voxels.BLOCK = 4

local BLOCK = Voxels.BLOCK
-- Ground deeper than this under the surface is slate.
local SOIL_DEPTH = 6
local CAVE_MARGIN = 8
-- Blocks this far under the stream's bed can't hold its water.
local UNDER_STREAM = 4
-- Rock this close to the cave is dark, so the walls look different from the hillside.
local CAVE_WALL_DEPTH = 8

-- How full a block is, from the distance between its middle and the surface (positive when inside).
-- Roblox draws the surface half a block outside of what the fill says, measured in Studio, so a block
-- whose middle is right on the surface has to be empty.
local function fillAt(distanceInside: number): number
	return math.clamp(distanceInside / BLOCK, 0, 1)
end

-- The lowest floor of the cave if any of it is near this square, or nil.
local function caveFloorNear(x: number, z: number, size: number): number?
	local lowest: number? = nil
	for _, points in Cave.paths do
		for _, point in points do
			-- Points are up to 90 studs apart, so half of that covers the tunnel between them.
			local reach = point.radius + CAVE_MARGIN + 45
			if
				point.x + reach > x
				and point.x - reach < x + size
				and point.z + reach > z
				and point.z - reach < z + size
			then
				lowest = math.min(lowest or point.floor, point.floor)
			end
		end
	end
	return lowest
end

-- Builds the blocks for the square whose lowest corner is (cornerX, cornerZ). `materials` gives the value
-- to store for each material name, plus "Air".
function Voxels.chunk(
	cornerX: number,
	cornerZ: number,
	blocks: number,
	materials: { [string]: any }
): Chunk
	local heights: { { number } } = {}
	local lowest, highest = math.huge, -math.huge
	for i = 1, blocks do
		local row = table.create(blocks, 0)
		for k = 1, blocks do
			local x, z = cornerX + (i - 0.5) * BLOCK, cornerZ + (k - 0.5) * BLOCK
			local height = Shape.heightAt(x, z)
			row[k] = height
			lowest = math.min(lowest, height)
			-- The river can reach under a leaning wall.
			if Shape.distanceToRiver(x, z) < Config.river.wallDistance + BLOCK then
				lowest = math.min(lowest, Shape.riverFloorAt(x, z))
			end
			highest = math.max(highest, height)
		end
		heights[i] = row
	end

	local caveFloor = caveFloorNear(cornerX, cornerZ, blocks * BLOCK)
	if caveFloor then
		lowest = math.min(lowest, caveFloor)
	end
	local bottomY = (math.floor(lowest / BLOCK) - 2) * BLOCK
	local waterTopY = (math.ceil(math.max(highest, Config.seaLevel) / BLOCK) + 1) * BLOCK
	-- Far out at sea nothing but water is above the floor, and one big block of it is faster than many small ones.
	local aboveGround = (math.ceil(highest / BLOCK) + 1) * BLOCK
	local topY = waterTopY
	if aboveGround < Config.seaLevel then
		topY, waterTopY = aboveGround, Config.seaLevel
	end
	local layers = (topY - bottomY) / BLOCK

	local material: Grid, solid: Grid, liquid: Grid = {}, {}, {}
	for i = 1, blocks do
		material[i], solid[i], liquid[i] = {}, {}, {}
		for j = 1, layers do
			material[i][j] = table.create(blocks, materials.Air)
			solid[i][j] = table.create(blocks, 0)
			liquid[i][j] = table.create(blocks, 0)
		end

		local x = cornerX + (i - 0.5) * BLOCK
		for k = 1, blocks do
			local z = cornerZ + (k - 0.5) * BLOCK
			local height = heights[i][k]
			local slope = Shape.slopeAt(x, z)
			local surface = materials[Surface.materialAt(x, z, height, slope)]
			local waterY = Shape.waterLevelAt(x, z, height)
			local depthAt = Shape.depthMeter(x, z, height, slope)

			for j = 1, layers do
				local blockY = bottomY + (j - 1) * BLOCK
				local above = height - (blockY + BLOCK / 2)
				local filled = fillAt(depthAt(blockY + BLOCK / 2))
				local nearCave = false
				if caveFloor and filled > 0 then
					local distance = Cave.distanceTo(x, blockY + BLOCK / 2, z)
					filled = math.min(filled, fillAt(distance))
					nearCave = distance < CAVE_WALL_DEPTH and above > SOIL_DEPTH
				end

				if filled > 0 then
					local deep = height - (blockY + BLOCK) > SOIL_DEPTH
					material[i][j][k] = if nearCave
						then materials.Basalt
						elseif deep then materials.Slate
						else surface
					solid[i][j][k] = filled
				end
				-- Under the edge of the waterfall there is air below the stream, and then the pool.
				local surfaceY = if blockY < height - UNDER_STREAM then Config.seaLevel else waterY
				if blockY < surfaceY and filled < 1 then
					-- Unlike ground, Roblox draws water exactly as high as its block is filled.
					liquid[i][j][k] = math.min((surfaceY - blockY) / BLOCK, 1)
				end
			end
		end
	end

	return {
		bottomY = bottomY,
		topY = topY,
		waterTopY = waterTopY,
		material = material,
		solid = solid,
		liquid = liquid,
	}
end

return Voxels
