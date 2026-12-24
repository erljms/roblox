--!strict
-- What the ground is made of. Names match Enum.Material.

local Config = require("../Config/Island")
local Shape = require("./Shape")

export type MaterialName = "Sand" | "Grass" | "LeafyGrass" | "Ground" | "Mud" | "Rock" | "Slate"

local Surface = {}

-- Every name that materialAt can return.
Surface.materials =
	{ "Sand", "Grass", "LeafyGrass", "Ground", "Mud", "Rock", "Slate" } :: { MaterialName }

local ROCK_SLOPE = 45
local BUNDOK_GRASS_SLOPE = 26
local BEACH_TOP = 4.5
local TERRACE_WALL_SLOPE = 20

function Surface.materialAt(x: number, z: number, height: number, slope: number): MaterialName
	if height < BEACH_TOP then
		return "Sand"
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

	if slope > ROCK_SLOPE then
		return "Rock"
	elseif height >= Config.bundokMinY then
		return if slope < BUNDOK_GRASS_SLOPE then "LeafyGrass" else "Slate"
	elseif height > Config.lowMaxY then
		return "LeafyGrass"
	end
	return "Grass"
end

return Surface
