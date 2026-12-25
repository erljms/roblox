--!strict
-- The trees and stumps, and which one stands where. Players can gather these.

local Config = require("../Config/Island")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model
export type TreeKind = "Pine" | "LeafyTree" | "TallTree"

local GREEN = PlantShapes.colors.GREEN
local LIME = PlantShapes.colors.LIME
local DARK_GREEN = PlantShapes.colors.DARK_GREEN
local TEAL = PlantShapes.colors.TEAL
local PINE_GREEN = PlantShapes.colors.PINE_GREEN
-- Close to the other green, so the layers show without looking like stripes.
local PINE_MIDDLE = { 62, 104, 58 }
local BARK = PlantShapes.colors.BARK
local DARK_BARK = PlantShapes.colors.DARK_BARK
local STRAW = PlantShapes.colors.STRAW

local piece = PlantShapes.piece
local pole = PlantShapes.pole
local round = PlantShapes.round

-- Leafy trees at least this large are the tall kind, with side branches.
local TALL_SIZE = 1.1

-- Roblox's own materials, so there is nothing to upload and all trees share the same two.
local WOOD_MATERIAL = "Wood"
local LEAF_MATERIAL = "Grass"
local WOOD_COLORS = { BARK, DARK_BARK, STRAW }

local TreePlants = {}

-- Which tree belongs on ground this high, for a tree of this size.
function TreePlants.kindFor(groundY: number, size: number): TreeKind
	if groundY > Config.lowMaxY then
		return "Pine"
	end
	return if size >= TALL_SIZE then "TallTree" else "LeafyTree"
end

-- What players bump into, at size 1.
TreePlants.trunks = {
	Pine = { width = 2, height = 20 },
	LeafyTree = { width = 3.4, height = 11 },
	TallTree = { width = 3.6, height = 18 },
} :: { [string]: { width: number, height: number } }

-- What stays behind when a tree is cut.
TreePlants.stumps = {
	Pine = "Stump",
	LeafyTree = "WideStump",
	TallTree = "WideStump",
} :: { [string]: string }

-- Roots that spread out from the bottom of a trunk. They are models of their own, so the outline of a tree
-- that a player aims at can leave them out.
local function roots(amount: number, length: number, width: number): Model
	local model: Model = {}
	for index = 1, amount do
		table.insert(
			model,
			piece(
				"Block",
				{ width, width, length },
				if index % 2 == 0 then BARK else DARK_BARK,
				width / 2,
				length * 0.45,
				index / amount * 360 + 15,
				-24
			)
		)
	end
	return model
end

-- A branch from the trunk to a place in the air, as one straight block.
local function branch(
	model: Model,
	yaw: number,
	fromY: number,
	toOut: number,
	toY: number,
	width: number
)
	local rise = toY - fromY
	table.insert(
		model,
		piece(
			"Block",
			{ width, width, math.sqrt(toOut * toOut + rise * rise) },
			if math.floor(yaw) % 2 == 0 then BARK else DARK_BARK,
			(fromY + toY) / 2,
			toOut / 2,
			yaw,
			math.deg(math.atan2(rise, toOut))
		)
	)
end

local function pine(): Model
	local model: Model = { pole(1.8, 12, BARK, -1.5), pole(1.2, 12, BARK, 10) }
	local tiers = 8
	for tier = 1, tiers do
		local share = (tier - 1) / (tiers - 1)
		local reach = 5.9 - 4.3 * share
		local height = 1.35 * reach + 1.6
		-- The layers get closer together as they get smaller, so no gaps show between them.
		local bottom = 4.4 + 21.5 * (1.3 - 0.3 * share) * share
		table.insert(
			model,
			piece(
				"Cone",
				{ 2 * reach, height, 2 * reach },
				if tier % 2 == 0 then PINE_MIDDLE else PINE_GREEN,
				bottom + height / 2,
				0,
				tier * 25
			)
		)
	end
	return model
end

-- Smooth clumps of leaves in three layers around the trunk: dark below, light on the sunny top.
local function crown(model: Model, bottom: number, size: number)
	for index = 1, 5 do
		local color = if index % 2 == 0 then TEAL else DARK_GREEN
		local y = bottom + index % 3 * 0.1 * size
		round(model, 1.75 * size, 0.72, color, y, 0.72 * size, index * 72)
	end
	for index = 1, 3 do
		local color = if index == 1 then DARK_GREEN else GREEN
		local y = bottom + (0.55 + index % 2 * 0.1) * size
		round(model, 1.6 * size, 0.72, color, y, 0.42 * size, index * 120 + 20)
	end
	round(model, 1.35 * size, 0.7, LIME, bottom + 1.05 * size, 0.15 * size, 40)
end

-- A small ball of leaves at the end of a side branch.
local function sideLeaves(model: Model, yaw: number, out: number, y: number, size: number)
	round(model, 1.6 * size, 0.75, DARK_GREEN, y, out, yaw)
	round(model, 1.1 * size, 0.75, LIME, y + 0.42 * size, out - 0.1 * size, yaw)
end

-- A wide old tree with a thick trunk and big branches.
local function leafyTree(): Model
	local model: Model = { pole(3.6, 6, BARK, -1), pole(3, 9, BARK, 3) }
	for index = 1, 6 do
		branch(model, index * 60, 8.5, 5, 14, 1.3)
	end
	crown(model, 14, 6.4)
	return model
end

-- A much taller one. Side branches on its bare trunk each carry leaves of their own.
local function tallTree(): Model
	local model: Model = { pole(4, 7, BARK, -1), pole(3.3, 9, BARK, 5), pole(2.6, 9, BARK, 13) }
	-- { turn, where it leaves the trunk, how far it reaches, how high it ends, size of its leaves }
	local sides = {
		{ 20, 8, 7.5, 11.5, 4 },
		{ 145, 10, 8, 13.8, 4.4 },
		{ 262, 9, 7, 13, 3.8 },
		{ 330, 13, 6.5, 16.5, 3.4 },
	}
	for _, side in sides do
		branch(model, side[1], side[2], side[3], side[4], 1)
		sideLeaves(model, side[1], side[3], side[4], side[5])
	end
	for index = 1, 5 do
		branch(model, index * 72 + 10, 17, 5, 22, 1.1)
	end
	crown(model, 22, 6)
	return model
end

local function stump(width: number): Model
	local model: Model = { pole(width, 2.2, BARK, -0.6), pole(width * 0.85, 0.12, STRAW, 1.55) }
	for _, root in roots(6, 0.6 * width + 0.8, 0.2 * width + 0.35) do
		table.insert(model, root)
	end
	return model
end

TreePlants.models = {
	Pine = pine(),
	LeafyTree = leafyTree(),
	TallTree = tallTree(),
	PineRoots = roots(5, 2.6, 0.8),
	LeafyTreeRoots = roots(8, 4, 1.2),
	TallTreeRoots = roots(8, 4.6, 1.4),
	Stump = stump(2),
	WideStump = stump(3.6),
} :: { [string]: Model }

for _, model in TreePlants.models do
	for _, part in model do
		part.material = if table.find(WOOD_COLORS, part.color) then WOOD_MATERIAL else LEAF_MATERIAL
	end
end

return TreePlants
