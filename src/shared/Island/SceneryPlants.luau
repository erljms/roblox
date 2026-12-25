--!strict
-- Plants, stones and foam that are only for looks. Nothing here may look like something players can gather.

local NumberStream = require("./NumberStream")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

local GREEN = PlantShapes.colors.GREEN
local LIME = PlantShapes.colors.LIME
local DARK_GREEN = PlantShapes.colors.DARK_GREEN
local TEAL = PlantShapes.colors.TEAL
local BARK = PlantShapes.colors.BARK
local STONE = PlantShapes.colors.STONE
local DARK_STONE = PlantShapes.colors.DARK_STONE
local MOSS = PlantShapes.colors.MOSS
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

local function tuft(): Model
	local model: Model = {}
	blades(model, 11, 9, 2, 42, GREEN, 0.22)
	blades(model, 12, 6, 1.3, 55, DARK_GREEN, 0.26)
	return model
end

local function fern(): Model
	local model: Model = {}
	leaves(model, 13, 9, 1.4, 0.42)
	return model
end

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

-- A small bush with light leaves on the sunny top.
local function bush(): Model
	local model: Model = {}
	for index = 1, 6 do
		lump(model, 1.7, 1, if index % 2 == 0 then TEAL else DARK_GREEN, 0.7, 1, index * 60)
	end
	for index = 1, 4 do
		lump(model, 1.3, 1, if index % 2 == 0 then LIME else GREEN, 1.7, 0.7, index * 90 + 20)
	end
	return model
end

-- Every stone that is only for looks is mossy or stands in the river, so nobody takes it for bato.
local function mossyRocks(): Model
	local model: Model = {}
	stone(model, 2.6, 0.2, 0, STONE)
	stone(model, 1.7, 1.7, 120, STONE)
	stone(model, 1.3, 1.8, 235, STONE)
	lump(model, 2.3, 0.45, MOSS, 1.75, 0.2, 20)
	lump(model, 1.4, 0.45, GREEN, 1.15, 1.7, 130)
	blades(model, 71, 8, 1.5, 60, GREEN, 0.2)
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

-- Old floor tiles in mixed sizes, tan and gray, with moss growing between them.
local function stoneTiles(): Model
	local model: Model = {}
	local tan, darkTan, gray = STONE, { 154, 132, 106 }, { 164, 160, 154 }
	-- { x, z, width, depth, color }
	local tiles: { { any } } = {
		{ -2.1, -2.1, 2.5, 2.1, tan },
		{ 0.6, -2.1, 2.7, 2.1, gray },
		{ 2.8, -1.4, 1.5, 3.4, darkTan },
		{ -2.6, 0.1, 1.6, 2.1, darkTan },
		{ -0.2, 0.1, 3, 2.1, tan },
		{ 2.8, 1.6, 1.5, 2.3, tan },
		{ -1.7, 2.3, 3.3, 2, gray },
		{ 0.95, 2.2, 1.8, 1.8, darkTan },
	}
	for index, tile in tiles do
		local x, z = tile[1], tile[2]
		local yaw = math.deg(math.atan2(-x, -z))
		local part = piece(
			"Block",
			{ tile[3], 0.4, tile[4] },
			tile[5],
			0.02 + index % 3 * 0.03,
			math.sqrt(x * x + z * z),
			yaw,
			index % 3 - 1
		)
		-- Undoes the turn that put it there, so all tiles line up.
		part.spin = -yaw + index % 2 * 3
		table.insert(model, part)
	end
	lump(model, 0.9, 0.4, MOSS, 0.15, 2.9, 40)
	lump(model, 0.7, 0.4, GREEN, 0.15, 1.2, 190)
	return model
end

local function pebbles(): Model
	return {
		piece("Block", { 0.8, 0.45, 0.6 }, STONE, 0.12, 0, 20, 8, 6),
		piece("Block", { 0.5, 0.35, 0.45 }, DARK_STONE, 0.08, 0.75, 130, -10, 5),
		piece("Block", { 0.35, 0.25, 0.4 }, STONE, 0.06, 0.8, 270, 6, -12),
	}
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
	Tuft = tuft(),
	Fern = fern(),
	Daisies = daisies(),
	Everlasting = everlasting(),
	Buttercups = buttercups(),
	Gumamela = gumamela(),
	Bush = bush(),
	MossyRocks = mossyRocks(),
	RiverRocks = riverRocks(),
	Foam = foam(),
	StoneTiles = stoneTiles(),
	Milflores = milflores(),
	Pebbles = pebbles(),
	Reeds = reeds(),
	Shells = shells(),
} :: { [string]: Model }

return SceneryPlants
