--!strict
-- What trees, rocks and plants look like while players take pieces out of them. Trees and rocks lose a bite
-- with every hit, and plants that are picked by hand lose some of their leaves or fruit.

local GatherPlants = require("../Island/GatherPlants")
local PlantShapes = require("../Island/PlantShapes")
local TreePlants = require("../Island/TreePlants")

type Model = PlantShapes.Model
type Piece = PlantShapes.Piece

export type Carving = {
	-- What gets smaller.
	body: Model,
	-- Each one takes a bite out of the body. They come in this order, on top of each other.
	bites: { Piece },
	-- What stays whole, like the leaves of a tree. Then the body can turn toward the player.
	rest: Model?,
}

local ChipShapes = {}

local FRESH_WOOD = { 226, 190, 134 }
local INNER_WOOD = { 204, 162, 106 }
local FRESH_STONE = { 208, 192, 168 }
local INNER_STONE = { 150, 138, 128 }
local FRESH_IRON_ROCK = { 150, 148, 156 }
local ORE = { 232, 116, 34 }

-- For the chips that fly off.
ChipShapes.colors = {
	Kahoy = { FRESH_WOOD, INNER_WOOD },
	Bato = { FRESH_STONE, INNER_STONE },
	Iron = { FRESH_IRON_ROCK, ORE },
	Kogon = { PlantShapes.colors.STRAW },
	Strawberry = { PlantShapes.colors.GREEN, PlantShapes.colors.DARK_GREEN },
	Kamote = { PlantShapes.colors.DARK_GREEN, { 118, 74, 128 } },
	-- Its petals.
	Carnation = { { 86, 140, 228 }, { 240, 248, 255 }, { 146, 192, 246 } },
} :: { [string]: { { number } } }

-- For the leaves that fall from each tree while it shakes: the colors of its own leaves.
ChipShapes.leaves = {} :: { [string]: { { number } } }
for look in TreePlants.trunks do
	local colors: { { number } } = {}
	for _, piece in TreePlants.models[look] do
		if piece.material == "Grass" and not table.find(colors, piece.color) then
			table.insert(colors, piece.color)
		end
	end
	ChipShapes.leaves[look] = colors
end

-- { turn away from the player who began, how much of the trunk is left there, from its middle to its edge }
local NOTCHES = {
	{ 0, 0.5 },
	{ 50, 0.5 },
	{ -50, 0.5 },
	{ 22, 0.36 },
	{ -22, 0.36 },
	{ 100, 0.5 },
	{ -100, 0.5 },
	{ 0, 0.2 },
	{ 62, 0.24 },
	{ -62, 0.24 },
	{ 145, 0.42 },
	{ -145, 0.42 },
}

-- How far the first and the last cut of a rock are from its middle, which is `ROCK_MIDDLE` above the ground.
local ROCK_FROM, ROCK_TO = 1.45, 0.62
local ROCK_MIDDLE = 0.8
-- How far up each cut faces. High ones too, so the rock gets lower and not only thinner.
local ROCK_UPS = { 42, 68, 26, 52, 80, 34, 60, 24, 48 }
-- Every cut turns this much further, so two after each other are never on the same side.
local ROCK_TURN = 137.5
-- Large enough to take away everything beyond a cut.
local CUTTER = 9

-- V-shaped notches at height `y`, from the front to the back. The trunk is always the first piece of a tree.
local function carveTree(name: string, y: number): Carving
	local tree = GatherPlants[name]
	local trunk = tree[1]
	local radius = trunk.size[2] / 2
	local bites: { Piece } = {}
	for index, notch in NOTCHES do
		local core = notch[2] * radius
		-- On its corner, a square block cuts a V.
		local side = 2 * radius
		local bite = PlantShapes.piece(
			"Block",
			{ 1.7 * radius, side, side },
			if index % 2 == 0 then INNER_WOOD else FRESH_WOOD,
			y,
			core + side / math.sqrt(2),
			notch[1],
			45
		)
		bite.material = trunk.material
		table.insert(bites, bite)
	end
	return { body = { trunk }, bites = bites, rest = table.move(tree, 2, #tree, 1, {}) }
end

-- Flat cuts from all around, each one closer to the middle than the last.
local function carveRock(name: string, colors: { { number } }): Carving
	local bites: { Piece } = {}
	for index, up in ROCK_UPS do
		local share = (index - 1) / (#ROCK_UPS - 1)
		local distance = ROCK_FROM + (ROCK_TO - ROCK_FROM) * share + CUTTER / 2
		table.insert(
			bites,
			PlantShapes.piece(
				"Block",
				{ CUTTER, CUTTER, CUTTER },
				colors[index % #colors + 1],
				ROCK_MIDDLE + math.sin(math.rad(up)) * distance,
				math.cos(math.rad(up)) * distance,
				index * ROCK_TURN % 360,
				up
			)
		)
	end
	return { body = GatherPlants[name], bites = bites, rest = nil }
end

ChipShapes.carvings = {
	Pine = carveTree("Pine", 2.6),
	LeafyTree = carveTree("LeafyTree", 1.9),
	TallTree = carveTree("TallTree", 2.4),
	Bato = carveRock("Bato", { FRESH_STONE, INNER_STONE }),
	Iron = carveRock("Iron", {
		ORE,
		FRESH_IRON_ROCK,
		FRESH_IRON_ROCK,
		FRESH_IRON_ROCK,
		FRESH_IRON_ROCK,
	}),
} :: { [string]: Carving }

-- The plant with fewer and fewer of the pieces that `isPicked` finds.
local function thinOut(name: string, stages: number, isPicked: (piece: Piece) -> boolean): { Model }
	local plant = GatherPlants[name]
	local total = 0
	for _, piece in plant do
		total += if isPicked(piece) then 1 else 0
	end
	local models: { Model } = {}
	for stage = 1, stages do
		local keep = math.ceil(total * (1 - stage / (stages + 1)))
		local model: Model = {}
		for _, piece in plant do
			if not isPicked(piece) then
				table.insert(model, piece)
			elseif keep > 0 then
				keep -= 1
				table.insert(model, piece)
			end
		end
		table.insert(models, model)
	end
	return models
end

-- Plants for bare hands. Fish are missing, because players catch a whole one each time.
ChipShapes.thinned = {
	Kogon = thinOut("Kogon", 4, function()
		return true
	end),
	-- Its berries are smaller than its leaves.
	Strawberry = thinOut("Strawberry", 3, function(piece)
		return piece.size[1] < 0.5
	end),
	-- The root in the middle stays until the end.
	Kamote = thinOut("Kamote", 2, function(piece)
		return piece.out > 0.5
	end),
} :: { [string]: { Model } }

-- Which stage shows that `left` of `total` pieces are still there. 0 is untouched, and with one piece left
-- it's always the last one. The hits in between are spread evenly.
function ChipShapes.stageFor(left: number, total: number, stages: number): number
	if left >= total then
		return 0
	end
	local share = (total - left) / math.max(total - 1, 1)
	return math.clamp(math.round(share * stages), 1, stages)
end

return ChipShapes
