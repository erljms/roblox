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
local PINE_LIGHT = PlantShapes.colors.PINE_LIGHT
local BARK = PlantShapes.colors.BARK
local DARK_BARK = PlantShapes.colors.DARK_BARK
local STRAW = PlantShapes.colors.STRAW

local piece = PlantShapes.piece
local pole = PlantShapes.pole
local lump = PlantShapes.lump

-- Leafy trees at least this large are the tall kind, with side branches.
local TALL_SIZE = 1.1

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
	local model: Model = { pole(1.8, 12, BARK, -1.5), pole(1.2, 18, BARK, 10) }
	local tiers = 11
	for tier = 1, tiers do
		local share = (tier - 1) / (tiers - 1)
		local reach = 5.8 - 4.5 * share
		-- The layers get closer together as they get smaller, so no gaps show between them.
		local y = 6.5 + 21.5 * (1.4 - 0.4 * share) * share
		for index = 1, 9 do
			-- Turning each layer hides the gaps of the one below it. Uneven lengths make it jagged.
			local yaw = index * 40 + tier * 23
			local long = reach * (0.86 + (index * 5 + tier) % 4 * 0.07)
			table.insert(
				model,
				piece(
					"Block",
					{ reach * 0.42, 0.75, long },
					if (index + tier) % 3 == 0 then PINE_LIGHT else PINE_GREEN,
					y,
					long * 0.46,
					yaw,
					-36
				)
			)
		end
	end
	table.insert(model, piece("Block", { 0.6, 3.2, 0.6 }, PINE_LIGHT, 28.8, 0, 20))
	return model
end

-- Leaves in three layers around the trunk: dark below, light on the sunny top.
local function crown(model: Model, bottom: number, size: number)
	for index = 1, 9 do
		local color = if index <= 4 then TEAL else DARK_GREEN
		local y = bottom + index % 3 * 0.18 * size
		lump(model, 1.05 * size, 0.85, color, y, 1.05 * size, index * 40)
	end
	for index = 1, 7 do
		local color = if index <= 3 then DARK_GREEN elseif index % 2 == 0 then GREEN else LIME
		local y = bottom + (0.62 + index % 2 * 0.16) * size
		lump(model, size, 0.85, color, y, 0.68 * size, index * 51 + 20)
	end
	for index = 1, 4 do
		local color = if index == 1 then GREEN else LIME
		lump(model, 0.82 * size, 0.85, color, bottom + 1.16 * size, 0.3 * size, index * 90 + 40)
	end
end

-- A small ball of leaves at the end of a side branch.
local function sideLeaves(model: Model, yaw: number, out: number, y: number, size: number)
	lump(model, size, 0.8, TEAL, y - 0.1 * size, out + 0.2 * size, yaw)
	lump(model, 0.9 * size, 0.8, DARK_GREEN, y, out, yaw + 14)
	lump(model, 0.9 * size, 0.8, DARK_GREEN, y, out, yaw - 14)
	lump(model, 0.85 * size, 0.8, GREEN, y + 0.35 * size, out, yaw + 5)
	lump(model, 0.6 * size, 0.8, LIME, y + 0.65 * size, out, yaw - 4)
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

return TreePlants
