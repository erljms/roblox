--!strict
-- What tools, the torch and the campfire look like, made of the same pieces as the plants. Tools are held at
-- their middle, with the handle pointing up and the working side to the front.

local PlantShapes = require("../Island/PlantShapes")

type Model = PlantShapes.Model

local piece = PlantShapes.piece
local pole = PlantShapes.pole
local ball = PlantShapes.ball

local WOOD = { 134, 84, 56 }
local DARK_WOOD = { 92, 56, 42 }
local BAND = { 104, 106, 118 }
local OLD_IRON = { 120, 98, 86 }
local ROCK = { 142, 144, 156 }
local METAL = { 196, 204, 216 }
local WATER = { 86, 176, 214 }
-- PropModels makes this color glow.
local FLAME = { 255, 150, 50 }
local EMBER = { 255, 214, 96 }

local function palakol(head: { number }, edge: { number }): Model
	return {
		pole(0.32, 3.4, WOOD, -1),
		pole(0.42, 0.5, DARK_WOOD, -1),
		piece("Block", { 0.4, 0.8, 1.1 }, head, 1.9, 0.3),
		piece("Block", { 0.26, 1.35, 0.5 }, edge, 1.85, 1),
	}
end

local function piko(head: { number }, tip: { number }): Model
	return {
		pole(0.32, 3.4, WOOD, -1),
		pole(0.42, 0.5, DARK_WOOD, -1),
		piece("Block", { 0.44, 0.5, 0.7 }, head, 2.1),
		piece("Block", { 0.34, 0.38, 1.2 }, head, 2, 0.8, 0, -14),
		piece("Block", { 0.34, 0.38, 1.2 }, head, 2, 0.8, 180, -14),
		piece("Block", { 0.22, 0.26, 0.6 }, tip, 1.72, 1.6, 0, -28),
		piece("Block", { 0.22, 0.26, 0.6 }, tip, 1.72, 1.6, 180, -28),
	}
end

local function balde(inside: { number }): Model
	return {
		pole(1.7, 1.6, WOOD, -1.9),
		pole(1.8, 0.2, BAND, -1.7),
		pole(1.8, 0.2, BAND, -0.7),
		pole(1.45, 0.06, inside, -0.32),
		piece("Block", { 0.12, 1, 0.12 }, BAND, 0.05, 0.6, 90, 25),
		piece("Block", { 0.12, 1, 0.12 }, BAND, 0.05, 0.6, 270, 25),
		piece("Block", { 0.9, 0.16, 0.16 }, DARK_WOOD, 0.45),
	}
end

local function siga(): Model
	local model: Model = {}
	for index = 1, 8 do
		PlantShapes.lump(model, 1, 0.8, if index % 2 == 0 then ROCK else BAND, 0.2, 1.7, index * 45)
	end
	for index = 1, 5 do
		table.insert(
			model,
			piece("Block", { 0.42, 2.2, 0.42 }, DARK_WOOD, 0.8, 0.6, index * 72, 34)
		)
	end
	table.insert(model, ball(1.3, FLAME, 1))
	table.insert(model, piece("Block", { 0.8, 0.8, 0.8 }, FLAME, 1.8, 0, 20, 45))
	table.insert(model, ball(0.7, EMBER, 1.5, 0.2, 90))
	return model
end

local PropShapes = {
	glowing = { FLAME, EMBER },
	shapes = {
		PalakolBasic = palakol(OLD_IRON, OLD_IRON),
		PalakolBato = palakol(ROCK, ROCK),
		PalakolIron = palakol(BAND, METAL),
		PikoBato = piko(ROCK, ROCK),
		PikoIron = piko(BAND, METAL),
		Balde = balde(DARK_WOOD),
		BaldeTubig = balde(WATER),
		Sulo = {
			pole(0.3, 2.8, WOOD, -1),
			pole(0.5, 0.6, DARK_WOOD, 1.5),
			ball(0.8, FLAME, 2.3),
			ball(0.5, EMBER, 2.7),
		},
		Siga = siga(),
	} :: { [string]: Model },
}

return PropShapes
