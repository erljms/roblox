--!strict
-- The crate and the treasure chest that lie on the beach after a flood.

local PlantShapes = require("../Island/PlantShapes")

type Model = PlantShapes.Model

local piece = PlantShapes.piece

local WOOD, DARK, LIGHT = { 150, 108, 70 }, { 104, 72, 48 }, { 178, 134, 90 }
local GOLD, ROPE = { 240, 190, 62 }, { 206, 182, 130 }
local ORANGE, WHITE = { 238, 104, 42 }, { 250, 247, 238 }

-- A piece to the left or right of the middle that still looks forward.
local function beside(x: number, shape: any, size: { number }, color: { number }, y: number)
	local item = piece(shape, size, color, y, math.abs(x), if x < 0 then 90 else -90)
	item.spin = -item.yaw
	return item
end

local function crate(): Model
	local model: Model = { piece("Block", { 3.4, 2.9, 3.4 }, WOOD, 1.5) }
	for side = 0, 3 do
		local yaw = side * 90
		for _, y in { 0.35, 2.7 } do
			table.insert(model, piece("Block", { 3.9, 0.5, 0.3 }, DARK, y, 1.8, yaw))
		end
		table.insert(
			model,
			piece(
				"Block",
				{ 3.6, 0.45, 0.22 },
				LIGHT,
				1.5,
				1.76,
				yaw,
				0,
				if side % 2 == 0 then 32 else -32
			)
		)
		table.insert(model, piece("Block", { 0.5, 3.1, 0.5 }, DARK, 1.55, 2.5, yaw + 45, 0))
	end
	for index = -1, 1 do
		table.insert(
			model,
			beside(
				index * 1.25,
				"Block",
				{ 1.15, 0.28, 3.9 },
				if index == 0 then LIGHT else WOOD,
				3.1
			)
		)
	end
	-- An orange float on a rope, so it can be seen from far away.
	table.insert(model, piece("Block", { 0.16, 0.16, 2.4 }, ROPE, 0.25, 2.8, 70))
	table.insert(model, piece("Ball", { 1.7, 1.7, 1.7 }, ORANGE, 0.75, 4.1, 70))
	table.insert(model, piece("Cylinder", { 0.4, 1.76, 1.76 }, WHITE, 0.75, 4.1, 70, 0, 90))
	return model
end

local function treasure(): Model
	local model: Model = {
		piece("Block", { 3.4, 1.6, 2.2 }, DARK, 0.8),
		piece("Cylinder", { 3.4, 2.2, 2.2 }, WOOD, 1.6),
		piece("Block", { 0.7, 0.8, 0.25 }, GOLD, 1.5, 1.15),
	}
	for _, x in { -1.45, 0, 1.45 } do
		table.insert(model, beside(x, "Block", { 0.32, 1.66, 2.3 }, GOLD, 0.8))
		table.insert(model, beside(x, "Cylinder", { 0.32, 2.32, 2.32 }, GOLD, 1.6))
	end
	-- Coins in the sand.
	for index = 1, 7 do
		table.insert(
			model,
			piece(
				"Cylinder",
				{ 0.1, 0.5, 0.5 },
				GOLD,
				0.12,
				1.7 + index % 3 * 0.35,
				index * 27 - 100,
				0,
				82
			)
		)
	end
	return model
end

return {
	Crate = crate(),
	Treasure = treasure(),
} :: { [string]: Model }
