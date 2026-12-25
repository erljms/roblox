--!strict
-- Rocks with flat tops that are only for looks. Every big one has grass or moss on top, because bare stone
-- is bato, which players gather.

local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

local GREEN = PlantShapes.colors.GREEN
local DARK_GREEN = PlantShapes.colors.DARK_GREEN
local MOSS = PlantShapes.colors.MOSS
local TAN = { 190, 166, 132 }
local SIDE = { 92, 84, 94 }
local DARK_SIDE = { 74, 68, 80 }
local BROWN = { 142, 110, 82 }
local CREAM = { 206, 192, 160 }

local blades = PlantShapes.blades
local lump = PlantShapes.lump
local piece = PlantShapes.piece

-- Three crossed blocks this much narrower than long make a full hexagon.
local HEXAGON = 1 / math.sqrt(3)

-- A flat, uneven, six-sided layer in two slightly different colors.
local function layer(
	model: Model,
	width: number,
	height: number,
	y: number,
	out: number,
	yaw: number,
	lean: number,
	color: { number },
	otherColor: { number }
)
	for turn = 0, 2 do
		local part = piece(
			"Block",
			{ width * HEXAGON * 1.06, height - turn * 0.05, width * (1 - turn * 0.09) },
			if turn == 1 then otherColor else color,
			y,
			out,
			yaw,
			lean
		)
		part.spin = 20 + turn * 60
		table.insert(model, part)
	end
end

-- A chunky rock: dark cracked sides, a lighter flat top, and `cover` on part of that top.
local function chunk(
	model: Model,
	width: number,
	height: number,
	out: number,
	yaw: number,
	lean: number,
	cover: number
)
	layer(model, width, height, height * 0.32, out, yaw, lean, SIDE, DARK_SIDE)
	layer(model, width * 0.94, 0.3, height * 0.82, out, yaw, lean, TAN, { 176, 152, 120 })
	if cover > 0 then
		layer(model, width * cover, 0.3, height * 0.82 + 0.16, out, yaw, lean, MOSS, GREEN)
	end
end

local function smallStones(model: Model, amount: number, out: number)
	for index = 1, amount do
		local size = 0.55 + index % 3 * 0.2
		lump(
			model,
			size,
			0.7,
			if index % 2 == 0 then SIDE else DARK_SIDE,
			size * 0.2,
			out + index % 2 * 0.35,
			index / amount * 360 + index % 3 * 14
		)
	end
end

-- A tall block with grass all over its top.
local function grassRock(): Model
	local model: Model = {}
	chunk(model, 3.4, 2.5, 0, 0, 5, 1.02)
	chunk(model, 1.7, 1.2, 2, 150, -6, 0.75)
	smallStones(model, 6, 2.3)
	for index = 1, 5 do
		-- Grass that hangs over the edge.
		lump(model, 0.95, 0.6, if index % 2 == 0 then MOSS else GREEN, 1.95, 1.45, index * 72 + 10)
	end
	local grass: Model = {}
	blades(grass, 71, 9, 1.1, 40, GREEN, 0.16)
	for _, blade in grass do
		blade.y += 2.1
		blade.out += 0.5
		table.insert(model, blade)
	end
	return model
end

-- Two wide, low steps of stone, partly covered with moss.
local function mossSlab(): Model
	local model: Model = {}
	chunk(model, 4, 1.5, 0, 0, -4, 0.7)
	chunk(model, 2.4, 0.9, 2.3, 70, 5, 0.72)
	smallStones(model, 6, 2.9)
	for index = 1, 3 do
		lump(model, 0.9, 0.5, if index == 2 then DARK_GREEN else MOSS, 1.05, 1.7, index * 110)
	end
	return model
end

-- A leaning rock between smaller ones, each with a green cap.
local function mossRock(): Model
	local model: Model = {}
	chunk(model, 2.3, 2.1, 0, 20, 12, 0.85)
	chunk(model, 1.6, 1.3, 1.5, 130, -9, 0.8)
	chunk(model, 1.4, 0.9, 1.6, 250, 8, 0.8)
	smallStones(model, 5, 2.1)
	blades(model, 72, 9, 1.2, 62, GREEN, 0.18)
	return model
end

-- Small flat stones, too low to be taken for bato.
local function pebbles(): Model
	return {
		piece("Block", { 0.95, 0.3, 0.7 }, BROWN, 0.08, 0, 20, 6, 4),
		piece("Block", { 0.6, 0.26, 0.5 }, CREAM, 0.07, 0.95, 130, -6, 5),
		piece("Block", { 0.45, 0.22, 0.5 }, TAN, 0.06, 0.9, 270, 6, -8),
		piece("Block", { 0.35, 0.2, 0.3 }, BROWN, 0.05, 1.3, 200, 4, 6),
	}
end

return {
	GrassRock = grassRock(),
	MossSlab = mossSlab(),
	MossRock = mossRock(),
	Pebbles = pebbles(),
} :: { [string]: Model }
