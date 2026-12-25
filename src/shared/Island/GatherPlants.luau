--!strict
-- Trees, rocks and plants that players will gather. Shown only in Studio until Phase 3 uses them.

local PlantShapes = require("./PlantShapes")
local TreePlants = require("./TreePlants")

type Model = PlantShapes.Model

local GREEN = PlantShapes.colors.GREEN
local DARK_GREEN = PlantShapes.colors.DARK_GREEN
local STONE = PlantShapes.colors.STONE
local DARK_STONE = PlantShapes.colors.DARK_STONE
local STRAW = PlantShapes.colors.STRAW

local piece = PlantShapes.piece
local blades = PlantShapes.blades
local lump = PlantShapes.lump
local stone = PlantShapes.stone

local function rock(top: { number }, spots: { number }): Model
	local model: Model = {}
	stone(model, 3.6, 0.2, 15, top)
	stone(model, 2.4, 1.9, 130, spots)
	stone(model, 1.9, 2, 250, top)
	return model
end

-- Gray rock with bright orange lumps on every side, easy to spot in a dark cave.
local function ironRock(): Model
	local gray, ore = { 116, 114, 120 }, { 232, 116, 34 }
	local model = rock(gray, gray)
	for index = 1, 5 do
		lump(model, 1.2 + index % 2 * 0.4, 0.9, ore, 0.9 + index % 3 * 0.3, 1.6, index * 72)
	end
	lump(model, 1.5, 0.9, ore, 2.3, 0.3, 40)
	return model
end

local function kogon(): Model
	local model: Model = {}
	blades(model, 51, 14, 4.4, 24, STRAW, 0.24)
	return model
end

local function strawberryPlant(): Model
	local model: Model = {}
	lump(model, 1.6, 0.9, GREEN, 0.4, 0.5, 0)
	lump(model, 1.7, 0.9, DARK_GREEN, 0.4, 0.5, 120)
	lump(model, 1.6, 0.9, GREEN, 0.4, 0.5, 240)
	for index = 1, 5 do
		table.insert(
			model,
			piece("Block", { 0.42, 0.42, 0.42 }, { 214, 42, 54 }, 0.55, 1.1, index * 72, 35, 35)
		)
	end
	return model
end

local function kamotePlant(): Model
	local model: Model = {}
	for index = 1, 8 do
		local color = if index % 2 == 0 then { 118, 74, 128 } else DARK_GREEN
		table.insert(
			model,
			piece("Block", { 0.8, 0.12, 0.9 }, color, 0.4 + index % 3 * 0.12, 0.85, index * 45, 16)
		)
	end
	lump(model, 1, 0.9, { 156, 82, 110 }, 0.15, 0, 0)
	return model
end

local function fish(): Model
	return {
		piece("Block", { 0.5, 0.9, 1.8 }, { 110, 150, 190 }, 0),
		piece("Block", { 0.3, 0.8, 0.8 }, { 84, 122, 170 }, 0, -1.1, 0, 45),
	}
end

local GatherPlants = {
	Bato = rock(STONE, DARK_STONE),
	Iron = ironRock(),
	Kogon = kogon(),
	Strawberry = strawberryPlant(),
	Kamote = kamotePlant(),
	Fish = fish(),
} :: { [string]: Model }

for name, model in TreePlants.models do
	GatherPlants[name] = model
end

return GatherPlants
