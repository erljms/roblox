--!strict
-- What the ground is made of. Names match Enum.Material.

local Config = require("../Config/Island")
local Landslides = require("./Landslides")
local Shape = require("./Shape")

export type MaterialName = "Sand" | "Grass" | "LeafyGrass" | "Ground" | "Mud" | "Slate" | "Basalt"

local Surface = {}

-- Every material the island uses. Basalt is only for the inside of the cave.
Surface.materials = {
	"Sand",
	"Grass",
	"LeafyGrass",
	"Ground",
	"Mud",
	"Slate",
	"Basalt",
} :: { MaterialName }

local CLIFF_SLOPE = 45
local BUNDOK_GRASS_SLOPE = 26
-- Width of the patches of grass on the steep sides, and how many degrees steeper they can grow.
local BUNDOK_PATCH = 45
local BUNDOK_PATCH_SLOPE = 30
local BEACH_TOP = 4.5
local WATERFALL_ROCK = 60
local STREAM_ROCK = 40
-- River banks higher than this, and this far from the shore, have grass instead of sand.
local RIVER_GRASS_BOTTOM = 0.5
local RIVER_GRASS_INLAND = 90
local TERRACE_WALL_SLOPE = 20
-- Width of the patches of darker grass, and how rare they are.
local PATCH_SIZE = 90
local PATCH_EDGE = 0.2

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
		-- Sand like the river below, except at the edge of the cliff.
		local pool = Config.river.path[1]
		return if Shape.distance(x, z, pool.x, pool.z) < STREAM_ROCK then "Slate" else "Sand"
	end

	-- Bare brown soil warns players about landslides.
	if Landslides.isRisk(x, z, height, slope) then
		return "Mud"
	end

	local field = Config.strawberryField
	if Shape.distance(x, z, field.x, field.z) < field.radius then
		return if math.floor(x / field.rowWidth) % 2 == 0 then "Ground" else "Grass"
	end

	-- The edge is wavy, so it doesn't look drawn with a compass.
	local shop = Config.shop
	local wave = 2.5 * math.sin(5 * math.atan2(z - shop.z, x - shop.x))
	if Shape.distance(x, z, shop.x, shop.z) < shop.soilRadius + wave then
		return "Ground"
	end

	-- Its end is at the edge of the terraces, so it comes before them.
	if Shape.distanceToPath(shop.trail, x, z) < shop.trailWidth then
		return "Ground"
	end

	if Shape.terraceShare(x, z) > 0.5 then
		local isBare = slope > TERRACE_WALL_SLOPE or Shape.terracePathShare(x, z) > 0.5
		return if isBare then "Ground" else "Grass"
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
		-- The peak is covered in moving grass, and uneven patches of it reach down the steep sides.
		local patch = math.noise(x / BUNDOK_PATCH + 0.4, z / BUNDOK_PATCH + 0.4, 8.6)
		local steepest = BUNDOK_GRASS_SLOPE + BUNDOK_PATCH_SLOPE * math.max(patch, 0)
		return if slope < steepest then "Grass" else "Slate"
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
