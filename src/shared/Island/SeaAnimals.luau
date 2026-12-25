--!strict
-- Animals in the sea that are only for looks: small fish for the schools, rays and seahorses. Players can't
-- catch any of them, so none may look like the ones in SeaCreatures.

local PieceTurns = require("./PieceTurns")
local PlantShapes = require("./PlantShapes")
local SeaPieces = require("./SeaPieces")

type Model = PlantShapes.Model
type Color = { number }

local piece = PlantShapes.piece
local branch = SeaPieces.branch

local BLACK = { 26, 26, 32 }

-- Very few pieces, because there are many of these at once.
local function schoolFish(back: Color, belly: Color, tail: Color, height: number): Model
	local model: Model = {}
	SeaPieces.body(model, 0.26, height, 1.5, back, belly)
	SeaPieces.tail(model, 0.62, 0.56, tail)
	table.insert(model, piece("Block", { 0.25, 0.1, 0.1 }, BLACK, height * 0.1, 0.5))
	return model
end

-- A stingray: a flat diamond with a long tail.
local function stingray(): Model
	local top, light = { 134, 122, 104 }, { 96, 150, 196 }
	local model: Model = {
		piece("Oval", { 3.2, 0.36, 2.7 }, top, 0),
		piece("Oval", { 1.4, 0.6, 1.9 }, { 112, 100, 88 }, 0.06, 0.05),
	}
	branch(model, { 0, 0, 1.2 }, { 0, 0.12, 3.4 }, 0.13, { 92, 82, 74 })
	for index = 1, 6 do
		table.insert(model, piece("Block", { 0.22, 0.1, 0.22 }, light, 0.14, 0.98, index * 60 + 12))
	end
	for _, side in { -1, 1 } do
		branch(model, { side * 0.3, 0.2, -0.62 }, { side * 0.3, 0.34, -0.62 }, 0.2, BLACK)
	end
	return model
end

-- Wide wings that get narrower and bend up, and two horns beside the mouth.
local function mantaRay(): Model
	local top, light = { 40, 46, 66 }, { 206, 214, 224 }
	local model: Model = {
		piece("Oval", { 3, 0.95, 4.8 }, top, 0, 0),
		piece("Oval", { 2.4, 0.7, 4 }, light, -0.2, 0.1),
	}
	for _, side in { -1, 1 } do
		for index = 0, 2 do
			local slant = side * (6 + index * 7)
			table.insert(
				model,
				PieceTurns.piece("Block", { 2, 0.36 - index * 0.08, 3.3 - index * 0.95 }, top, {
					side * (1.7 + index * 1.55),
					0.08 + index * index * 0.14 + index * 0.1,
					index * 0.45,
				}, PieceTurns.times(PieceTurns.turnZ(slant), PieceTurns.turnY(-side * 14)))
			)
		end
		branch(model, { side * 0.85, 0, -1.9 }, { side * 0.7, -0.1, -3 }, 0.3, top)
		branch(
			model,
			{ side * 1.16, 0.12, -1.7 },
			{ side * 1.24, 0.12, -1.7 },
			0.24,
			{ 230, 230, 220 }
		)
	end
	branch(model, { 0, 0.1, 2 }, { 0, 0.2, 5.4 }, 0.16, top)
	return model
end

-- Stands upright, with a curled tail.
local function seahorse(): Model
	local color, light, dark = { 244, 158, 50 }, { 252, 206, 110 }, { 206, 104, 36 }
	local model: Model = {}
	local spine = {
		{ 0, 1.9, -0.1 },
		{ 0, 1.3, 0.12 },
		{ 0, 0.7, -0.08 },
		{ 0, 0.1, 0.06 },
		{ 0, -0.45, 0.1 },
		{ 0, -0.85, -0.1 },
		{ 0, -0.8, -0.42 },
		{ 0, -0.5, -0.4 },
	}
	local widths = { 0.42, 0.6, 0.62, 0.42, 0.3, 0.24, 0.18 }
	for index, width in widths do
		branch(
			model,
			spine[index],
			spine[index + 1],
			width,
			if index % 2 == 0 then light else color
		)
	end
	branch(model, { 0, 2, 0.24 }, { 0, 1.94, -0.4 }, 0.5, color)
	branch(model, { 0, 1.92, -0.3 }, { 0, 1.8, -0.98 }, 0.2, light)
	branch(model, { 0, 2.1, 0.06 }, { 0, 2.56, 0.14 }, 0.2, dark)
	branch(model, { 0, 2.06, -0.16 }, { 0, 2.06, -0.28 }, 0.18, BLACK)
	for _, side in { -1, 1 } do
		branch(model, { side * 0.22, 2.06, -0.16 }, { side * 0.29, 2.06, -0.16 }, 0.17, BLACK)
	end
	table.insert(model, piece("Block", { 0.08, 0.8, 0.5 }, dark, 0.95, -0.44, 0, 14))
	return model
end

return {
	-- Round scad and yellowtail fusilier, the fish that swim in schools.
	Galunggong = schoolFish({ 60, 104, 132 }, { 214, 226, 226 }, { 178, 196, 128 }, 0.42),
	DalagangBukid = schoolFish({ 58, 122, 220 }, { 244, 150, 150 }, { 250, 206, 60 }, 0.52),
	Stingray = stingray(),
	MantaRay = mantaRay(),
	Seahorse = seahorse(),
} :: { [string]: Model }
