--!strict
-- What stands in the river and the stream: stones in three sizes, foam around them, and grass. All of it
-- grows from the bed, so nothing seems to float.

local NumberStream = require("./NumberStream")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

local colors = PlantShapes.colors
local WET = { 84, 78, 86 }
local WARM = { 194, 166, 136 }

local lump = PlantShapes.lump
local stone = PlantShapes.stone
local piece = PlantShapes.piece

local WaterPlants = {}

-- How far each stone reaches above the bed at size 1, and how wide its ring of foam is.
WaterPlants.stones = {
	SmallStones = { height = 1.5, foam = 0.6 },
	MediumStones = { height = 5, foam = 0.9 },
	LargeStones = { height = 6.6, foam = 1.55 },
} :: { [string]: { height: number, foam: number } }

local function smallStones(): Model
	local model: Model = {}
	stone(model, 2.2, 0.2, 0, colors.STONE)
	stone(model, 1.5, 1.6, 110, WARM)
	stone(model, 1.2, 1.5, 200, colors.STONE)
	stone(model, 0.9, 1.7, 300, WARM)
	return model
end

local function mediumStones(): Model
	local model: Model = {}
	lump(model, 4.2, 1, WET, 1, 0, 0)
	lump(model, 3.6, 0.9, colors.DARK_STONE, 2.9, 0.1, 40)
	lump(model, 3, 0.62, colors.STONE, 4.1, 0.1, 70)
	stone(model, 2, 2, 150, WARM)
	stone(model, 1.4, 2.1, 280, colors.STONE)
	return model
end

local function largeStones(): Model
	local model: Model = {}
	lump(model, 6.8, 0.8, WET, 1.4, 0, 0)
	lump(model, 6, 0.75, colors.DARK_STONE, 3.6, 0.2, 35)
	lump(model, 5.1, 0.55, colors.STONE, 5.5, 0.2, 75)
	-- A lower one that leans against it, and some small ones on the bed.
	lump(model, 4, 1, WET, 1.4, 3, 130)
	lump(model, 3.3, 0.9, WARM, 3.7, 3, 135)
	stone(model, 2.2, 3.7, 250, colors.STONE)
	stone(model, 1.6, 3.9, 320, WARM)
	return model
end

-- White water that lies flat around a stone.
local function foam(): Model
	local model: Model = {}
	local random = NumberStream.new(81)
	for index = 1, 26 do
		-- An inner ring that touches the stone, and broken bits further out.
		local out = if index <= 16 then 2.3 + random() * 0.4 else 3 + random() * 0.8
		table.insert(
			model,
			piece(
				"Block",
				{ 0.5 + random() * 0.9, 0.08, 0.18 + random() * 0.3 },
				colors.WHITE,
				index % 2 * 0.02,
				out,
				index * 22.5 + random() * 14
			)
		)
	end
	return model
end

-- Long soft blades that stand on the bed and bend over.
local function waterGrass(): Model
	local model: Model = {}
	local random = NumberStream.new(83)
	for index = 1, 9 do
		PlantShapes.leaf(
			model,
			index * 40 + random() * 20,
			2.4 + random() * 1.4,
			0.24,
			84 - random() * 18,
			22 + random() * 18,
			colors.DARK_GREEN,
			if index % 3 == 0 then colors.LIME else colors.GREEN
		)
	end
	return model
end

WaterPlants.models = {
	SmallStones = smallStones(),
	MediumStones = mediumStones(),
	LargeStones = largeStones(),
	Foam = foam(),
	WaterGrass = waterGrass(),
} :: { [string]: Model }

return WaterPlants
