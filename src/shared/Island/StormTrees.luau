--!strict
-- What trees look like after strong wind broke a branch off, and the branch that flies away. Only for looks:
-- a damaged tree gives as much Kahoy as a whole one.

local PlantShapes = require("./PlantShapes")
local TreePlants = require("./TreePlants")

type Model = PlantShapes.Model
type Piece = PlantShapes.Piece

local StormTrees = {}

local colors = PlantShapes.colors
-- Light wood where a branch snapped off.
local FRESH_WOOD = { 206, 168, 116 }
-- Which side of a tree loses its branch. These are turns of real branches in TreePlants.
local TALL_SIDES = { 145, 330 }
local LEAFY_SIDES = { 72, 216, 260 }
-- The layers of a pine that lose most of their needles, counted from the bottom, and how much is left of them.
local PINE_LAYERS: { [number]: number } = { [2] = 0.5, [5] = 0.45 }

local function copyOf(piece: Piece): Piece
	return table.clone(piece)
end

-- The sharp end that stays on the trunk.
local function stub(y: number, out: number, yaw: number, width: number): { Piece }
	local wood = PlantShapes.piece("Block", { width, width, 2.6 }, colors.BARK, y, out, yaw, 30)
	local fresh = PlantShapes.piece(
		"Block",
		{ width * 0.7, width * 0.7, 0.5 },
		FRESH_WOOD,
		y + 0.72,
		out + 1.25,
		yaw,
		30
	)
	wood.material, fresh.material = "Wood", "Wood"
	return { wood, fresh }
end

local function tornPine(): Model
	local model: Model = {}
	local layer = 0
	for _, whole in TreePlants.models.Pine do
		local piece = copyOf(whole)
		if piece.shape == "Cone" then
			layer += 1
			local left = PINE_LAYERS[layer]
			if left then
				piece.size = { piece.size[1] * left, piece.size[2], piece.size[3] * left }
			end
		end
		table.insert(model, piece)
	end
	table.move(stub(6.2, 1.6, 40, 0.5), 1, 2, #model + 1, model)
	table.move(stub(15.5, 1.1, 200, 0.4), 1, 2, #model + 1, model)
	return model
end

-- Without everything on these sides that is further from the trunk than `out`. The trunk itself stays.
local function without(name: string, sides: { number }, out: number): Model
	local model: Model = {}
	for _, whole in TreePlants.models[name] do
		if whole.out < out or not table.find(sides, whole.yaw) then
			table.insert(model, copyOf(whole))
		end
	end
	return model
end

local function tornTallTree(): Model
	local model = without("TallTree", TALL_SIDES, 1)
	table.move(stub(10.8, 2.2, TALL_SIDES[1], 1), 1, 2, #model + 1, model)
	table.move(stub(13.8, 1.9, TALL_SIDES[2], 1), 1, 2, #model + 1, model)
	return model
end

-- A branch with leaves, around its own middle. It is about as long as one that is missing.
local function branch(length: number, leaves: { { number } }, isPine: boolean): Model
	local dark = if isPine then colors.PINE_GREEN else colors.DARK_GREEN
	local light = if isPine then colors.PINE_LIGHT else colors.GREEN
	local wood = PlantShapes.piece("Block", { 0.45, 0.45, length }, colors.BARK, 0)
	wood.material = "Wood"
	local model: Model = { wood }
	for index, leaf in leaves do
		local size = leaf[1]
		local piece = PlantShapes.piece(
			"Round",
			{ size, size * 0.6, size },
			if index % 2 == 0 then light else dark,
			leaf[2],
			leaf[3],
			leaf[4]
		)
		piece.material = "Grass"
		table.insert(model, piece)
	end
	return model
end

-- The same names as in TreePlants.trunks.
StormTrees.torn = {
	Pine = tornPine(),
	LeafyTree = without("LeafyTree", LEAFY_SIDES, 2),
	TallTree = tornTallTree(),
} :: { [string]: Model }

StormTrees.branches = {
	Pine = branch(5, { { 2.6, 0.2, 0.8, 0 }, { 2, 0.4, 2, 0 }, { 1.5, 0.1, 0.6, 180 } }, true),
	LeafyTree = branch(6, { { 3.4, 0.3, 2, 0 }, { 2.4, 1, 1, 30 }, { 2.2, 0, 0.6, 150 } }, false),
	TallTree = branch(
		7,
		{ { 3.8, 0.4, 2.4, 0 }, { 2.6, 1.2, 1.2, 330 }, { 2.4, 0, 0.8, 160 } },
		false
	),
} :: { [string]: Model }

-- Which tree has a trunk of this width and height, at any size. Nil for anything else.
function StormTrees.kindOf(width: number, height: number): string?
	for kind, trunk in TreePlants.trunks do
		if math.abs(height / width - trunk.height / trunk.width) < 0.05 then
			return kind
		end
	end
	return nil
end

return StormTrees
