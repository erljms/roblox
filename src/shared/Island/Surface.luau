--!strict
-- What the ground is made of. Names match Enum.Material.

local Config = require("../Config/Island")
local Shape = require("./Shape")

export type MaterialName = "Sand" | "Grass" | "LeafyGrass" | "Ground" | "Mud" | "Slate" | "Basalt"

local Surface = {}

-- Every material the island uses. Basalt is only for the inside of the cave.
Surface.materials =
	{ "Sand", "Grass", "LeafyGrass", "Ground", "Mud", "Slate", "Basalt" } :: { MaterialName }

local CLIFF_SLOPE = 45
local BUNDOK_GRASS_SLOPE = 26
local BEACH_TOP = 4.5
local WATERFALL_ROCK = 60
local TERRACE_WALL_SLOPE = 20

function Surface.materialAt(x: number, z: number, height: number, slope: number): MaterialName
	if height < BEACH_TOP then
		-- Sand looks wrong under a waterfall.
		local pool = Config.river.path[1]
		return if Shape.distance(x, z, pool.x, pool.z) < WATERFALL_ROCK then "Slate" else "Sand"
	end
	if Shape.distanceToStream(x, z) < 0 then
		return "Slate"
	end

	-- Bare brown soil warns players about landslides.
	local halfSize = Config.landslides.size / 2
	for _, area in Config.landslides.areas do
		if math.abs(x - area.x) <= halfSize and math.abs(z - area.z) <= halfSize then
			return "Mud"
		end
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
	elseif height > Config.lowMaxY then
		return "LeafyGrass"
	end
	return "Grass"
end

return Surface
