--!strict
-- Flowers, river rocks and small things that are only for looks, joined with GrassPlants and RockPlants.
-- Nothing here may look like something players can gather.

local GrassPlants = require("./GrassPlants")
local NumberStream = require("./NumberStream")
local PlantShapes = require("./PlantShapes")
local RockPlants = require("./RockPlants")

type Model = PlantShapes.Model

local GREEN = PlantShapes.colors.GREEN
local DARK_GREEN = PlantShapes.colors.DARK_GREEN
local TEAL = PlantShapes.colors.TEAL
local BARK = PlantShapes.colors.BARK
local STONE = PlantShapes.colors.STONE
local WHITE = PlantShapes.colors.WHITE
local YELLOW = PlantShapes.colors.YELLOW
local ORANGE = PlantShapes.colors.ORANGE
local RED = PlantShapes.colors.RED
local BLUE = PlantShapes.colors.BLUE
local PINK = PlantShapes.colors.PINK

local piece = PlantShapes.piece
local blades = PlantShapes.blades
local leaves = PlantShapes.leaves
local flowers = PlantShapes.flowers
local blueSprigs = PlantShapes.blueSprigs
local lump = PlantShapes.lump
local stone = PlantShapes.stone

local function daisies(): Model
	local model: Model = {}
	leaves(model, 21, 8, 1.1, 0.42)
	flowers(model, 22, 6, { WHITE }, YELLOW, 1, 1.9)
	return model
end

-- Baguio's strawflowers.
local function everlasting(): Model
	local model: Model = {}
	leaves(model, 31, 7, 1.1, 0.4)
	blades(model, 32, 6, 1.7, 50, DARK_GREEN, 0.18)
	flowers(model, 33, 5, { ORANGE }, YELLOW, 1.1, 2.1)
	return model
end

local function buttercups(): Model
	local model: Model = {}
	leaves(model, 35, 7, 1, 0.38)
	blades(model, 36, 6, 1.8, 48, GREEN, 0.16)
	flowers(model, 37, 5, { YELLOW }, ORANGE, 0.85, 1.7)
	blueSprigs(model, 3, 1.9)
	return model
end

-- Gumamela, the big red and pink flowers beside the river.
local function gumamela(): Model
	local model: Model = {}
	leaves(model, 61, 9, 1.3, 0.75)
	flowers(model, 62, 5, { RED, PINK, RED }, YELLOW, 1.35, 1.5)
	return model
end

-- Milflores, the round blue and pink flowers that grow all over Baguio.
local function milflores(): Model
	local model: Model = {}
	lump(model, 1.9, 1, DARK_GREEN, 0.6, 0.6, 0)
	lump(model, 2, 1, TEAL, 0.6, 0.6, 125)
	lump(model, 1.8, 1, GREEN, 0.7, 0.6, 240)
	for index = 1, 7 do
		local color = if index % 3 == 0 then PINK else BLUE
		local out = if index == 7 then 0.1 else 1
		local y = if index == 7 then 1.7 else 1.1 + index % 2 * 0.35
		lump(model, 0.9, 1, color, y, out, index * 60)
	end
	return model
end

local function riverRocks(): Model
	local model: Model = {}
	stone(model, 2.9, 0.3, 10, STONE)
	stone(model, 1.9, 2, 100, { 194, 166, 136 })
	stone(model, 1.5, 2, 215, STONE)
	return model
end

-- White water that lies flat around the river's rocks.
local function foam(): Model
	local model: Model = {}
	local random = NumberStream.new(81)
	for index = 1, 26 do
		-- An inner ring that touches the rocks, and broken bits further out.
		local out = if index <= 16 then 2.3 + random() * 0.4 else 3 + random() * 0.8
		table.insert(
			model,
			piece(
				"Block",
				{ 0.5 + random() * 0.9, 0.08, 0.18 + random() * 0.3 },
				WHITE,
				index % 2 * 0.02,
				out,
				index * 22.5 + random() * 14
			)
		)
	end
	return model
end

local function reeds(): Model
	local model: Model = {}
	blades(model, 41, 10, 4.2, 18, GREEN, 0.22)
	for index = 1, 3 do
		table.insert(model, piece("Block", { 0.12, 3.8, 0.12 }, GREEN, 1.9, 0.4, index * 120))
		table.insert(model, piece("Block", { 0.3, 0.9, 0.3 }, BARK, 4, 0.4, index * 120))
	end
	return model
end

local function shells(): Model
	return {
		piece("Block", { 0.5, 0.16, 0.45 }, WHITE, 0.08, 0.2, 0, 12, 0),
		piece("Block", { 0.36, 0.14, 0.3 }, PINK, 0.06, 0.7, 140, -8, 10),
		piece("Block", { 0.3, 0.14, 0.34 }, WHITE, 0.06, 0.6, 250, 0, 14),
	}
end

local SceneryPlants = {
	Daisies = daisies(),
	Everlasting = everlasting(),
	Buttercups = buttercups(),
	Gumamela = gumamela(),
	RiverRocks = riverRocks(),
	Foam = foam(),
	Milflores = milflores(),
	Reeds = reeds(),
	Shells = shells(),
} :: { [string]: Model }

for _, group in { GrassPlants, RockPlants } do
	for name, model in group do
		SceneryPlants[name] = model
	end
end

return SceneryPlants
