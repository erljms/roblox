--!strict
-- Green grasses and bushes in different shapes, only for looks. They stay green and low, because tall
-- straw-colored grass is kogon, which players gather.

local NumberStream = require("./NumberStream")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

local GREEN = PlantShapes.colors.GREEN
local LIME = PlantShapes.colors.LIME
local DARK_GREEN = PlantShapes.colors.DARK_GREEN
local TEAL = PlantShapes.colors.TEAL

local leaf = PlantShapes.leaf
local lump = PlantShapes.lump
local piece = PlantShapes.piece

-- A ring of leaves. `rise` is how steeply they stand, and `bend` how far their ends hang down.
local function ring(
	model: Model,
	seed: number,
	amount: number,
	length: number,
	width: number,
	rise: number,
	bend: number,
	color: { number },
	tipColor: { number }
)
	local random = NumberStream.new(seed)
	for index = 1, amount do
		leaf(
			model,
			index / amount * 360 + seed * 17 + random() * 24,
			length * (0.75 + 0.25 * random()),
			width,
			rise + (random() - 0.5) * 16,
			bend,
			color,
			tipColor
		)
	end
end

-- Spiky grass that opens like a fountain.
local function tuft(): Model
	local model: Model = {}
	ring(model, 11, 8, 1.9, 0.2, 38, 40, DARK_GREEN, GREEN)
	ring(model, 12, 6, 2.3, 0.2, 66, 34, DARK_GREEN, GREEN)
	ring(model, 14, 3, 2.3, 0.2, 82, 12, GREEN, LIME)
	return model
end

-- A few broad leaves that stand up, over smaller ones that lie low.
local function broadLeaf(): Model
	local model: Model = {}
	ring(model, 15, 6, 1.5, 0.5, 30, 28, TEAL, DARK_GREEN)
	ring(model, 16, 4, 2.2, 0.5, 58, 20, DARK_GREEN, GREEN)
	ring(model, 17, 2, 2.9, 0.52, 80, 10, GREEN, LIME)
	return model
end

-- A thick, low clump of short leaves, dark at the bottom and light on top.
local function leafClump(): Model
	local model: Model = {}
	lump(model, 1.7, 0.8, TEAL, 0.3, 0, 0)
	ring(model, 18, 8, 1.8, 0.42, 18, 20, TEAL, DARK_GREEN)
	ring(model, 19, 6, 1.7, 0.4, 46, 26, DARK_GREEN, GREEN)
	ring(model, 23, 4, 1.7, 0.36, 72, 20, GREEN, LIME)
	return model
end

-- Big round leaves on short stems.
local function roundLeaf(): Model
	local model: Model = {}
	-- { turn, out, height, width, lean, color }
	local rounds: { { any } } = {
		{ 0, 0.95, 0.35, 1.3, 14, TEAL },
		{ 75, 1, 0.4, 1.2, 12, DARK_GREEN },
		{ 145, 0.95, 0.35, 1.35, 16, TEAL },
		{ 215, 1, 0.4, 1.2, 12, DARK_GREEN },
		{ 290, 1, 0.38, 1.25, 14, TEAL },
		{ 35, 0.6, 0.95, 1.2, 34, GREEN },
		{ 160, 0.6, 1.05, 1.25, 36, GREEN },
		{ 275, 0.45, 1.35, 1.1, 48, LIME },
	}
	for _, round in rounds do
		local turn, out, height, width, lean = round[1], round[2], round[3], round[4], round[5]
		table.insert(
			model,
			piece("Cylinder", { 0.1, width, width }, round[6], height, out, turn, lean, 90)
		)
		leaf(model, turn, math.sqrt(out * out + height * height), 0.14, 50, 10, TEAL, TEAL)
	end
	return model
end

-- Long leaves that hang down at the tip.
local function fern(): Model
	local model: Model = {}
	ring(model, 13, 8, 2.8, 0.42, 40, 58, TEAL, DARK_GREEN)
	ring(model, 24, 5, 2.4, 0.4, 62, 62, DARK_GREEN, GREEN)
	return model
end

-- A round bush with light leaves on the sunny top and a few that stick out.
local function bush(): Model
	local model: Model = {}
	for index = 1, 7 do
		lump(model, 1.6, 1, if index % 2 == 0 then TEAL else DARK_GREEN, 0.7, 1.15, index * 51)
	end
	for index = 1, 6 do
		lump(
			model,
			1.5,
			1,
			if index % 3 == 0 then DARK_GREEN else GREEN,
			1.45,
			0.9,
			index * 60 + 20
		)
	end
	for index = 1, 3 do
		lump(model, 1.25, 0.9, LIME, 2.05, 0.4, index * 120)
	end
	ring(model, 25, 7, 2.3, 0.34, 34, -8, TEAL, GREEN)
	ring(model, 26, 4, 2.9, 0.34, 66, -8, GREEN, LIME)
	return model
end

return {
	Tuft = tuft(),
	BroadLeaf = broadLeaf(),
	LeafClump = leafClump(),
	RoundLeaf = roundLeaf(),
	Fern = fern(),
	Bush = bush(),
} :: { [string]: Model }
