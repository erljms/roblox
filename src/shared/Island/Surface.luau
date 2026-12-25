--!strict
-- What the ground is made of. Names match Enum.Material.

local Config = require("../Config/Island")
local Landslides = require("./Landslides")
local Shape = require("./Shape")

export type MaterialName =
	"Sand"
	| "Grass"
	| "LeafyGrass"
	| "Ground"
	| "Cobblestone"
	| "Mud"
	| "Slate"
	| "Basalt"

local Surface = {}

-- Every material the island uses. Basalt is only for the inside of the cave.
Surface.materials = {
	"Sand",
	"Grass",
	"LeafyGrass",
	"Ground",
	"Cobblestone",
	"Mud",
	"Slate",
	"Basalt",
} :: { MaterialName }

local CLIFF_SLOPE = 45
local BUNDOK_GRASS_SLOPE = 26
local BEACH_TOP = 4.5
local WATERFALL_ROCK = 60
-- River banks higher than this, and this far from the shore, have grass instead of sand.
local RIVER_GRASS_BOTTOM = 0.5
local RIVER_GRASS_INLAND = 90
local TERRACE_WALL_SLOPE = 20
-- Width of the patches of darker grass, and how rare they are.
local PATCH_SIZE = 90
local PATCH_EDGE = 0.2
-- The same for patches of old stone tiles. They are only on ground flat enough for a floor.
local STONE_SIZE = 65
local STONE_EDGE = 0.62
local STONE_MAX_SLOPE = 14
-- Stone tiles also surround the ruins and the store.
local RUIN_STONE = 20
local SHOP_STONE = 14
-- Loose patches stay this far from the river, or they would hang over its cliffs.
local STONE_RIVER_GAP = 60

local function isStoneFloor(x: number, z: number, slope: number): boolean
	if slope > STONE_MAX_SLOPE then
		return false
	end
	for _, ruin in Config.ruins do
		if Shape.distance(x, z, ruin.x, ruin.z) < RUIN_STONE then
			return true
		end
	end
	if Shape.distance(x, z, Config.shop.x, Config.shop.z) < SHOP_STONE then
		return true
	end
	local forest = Config.pineForest
	if
		Shape.distance(x, z, forest.x, forest.z) < forest.radius
		or Shape.distanceToRiver(x, z) < STONE_RIVER_GAP
	then
		return false
	end
	return math.noise(x / STONE_SIZE + 0.7, z / STONE_SIZE + 0.7, 5.3) > STONE_EDGE
end

function Surface.materialAt(x: number, z: number, height: number, slope: number): MaterialName
	-- Grass grows down to the river's water, away from the beach.
	local onRiverBank = height > RIVER_GRASS_BOTTOM
		and height < BEACH_TOP
		and Shape.distanceInland(x, z) > RIVER_GRASS_INLAND
		and Shape.distance(x, z, Config.river.path[1].x, Config.river.path[1].z)
			>= WATERFALL_ROCK
	if height < BEACH_TOP and not onRiverBank then
		-- Sand looks wrong under a waterfall.
		local pool = Config.river.path[1]
		return if Shape.distance(x, z, pool.x, pool.z) < WATERFALL_ROCK then "Slate" else "Sand"
	end
	if Shape.distanceToStream(x, z) < 0 then
		return "Slate"
	end

	-- Bare brown soil warns players about landslides.
	if Landslides.isRisk(x, z, height, slope) then
		return "Mud"
	end

	local field = Config.strawberryField
	if Shape.distance(x, z, field.x, field.z) < field.radius then
		return if math.floor(x / field.rowWidth) % 2 == 0 then "Ground" else "Grass"
	end

	if Shape.terraceShare(x, z) > 0.5 then
		return if slope > TERRACE_WALL_SLOPE then "Ground" else "Grass"
	end

	local cave = Config.cave
	local onTrail = Shape.distanceToPath(cave.trail, x, z) < cave.trailWidth
	local inYard = Shape.distanceToPath(cave.yard.path, x, z) < cave.yard.profile[2][1]
	if onTrail or inYard then
		return "Ground"
	end

	if slope > CLIFF_SLOPE then
		return "Slate"
	elseif height >= Config.bundokMinY then
		return if slope < BUNDOK_GRASS_SLOPE then "LeafyGrass" else "Slate"
	end

	if isStoneFloor(x, z, slope) then
		return "Cobblestone"
	end

	-- Only Grass has blades that move in the wind, so most of the island is Grass. Darker patches keep it
	-- from looking like one flat color, and the floor of the pine forest is dark everywhere.
	local forest = Config.pineForest
	if height > Config.lowMaxY and Shape.distance(x, z, forest.x, forest.z) < forest.radius then
		return "LeafyGrass"
	end
	local patch = math.noise(x / PATCH_SIZE + 0.4, z / PATCH_SIZE + 0.4, 0.4)
	return if patch > PATCH_EDGE then "LeafyGrass" else "Grass"
end

return Surface
