--!strict
-- The bodies of the small animals that are only for looks. They look toward -Z, and wings are separate parts.
-- None may look like something that players can catch or gather.

local PieceTurns = require("./PieceTurns")
local PlantShapes = require("./PlantShapes")
local SeaPieces = require("./SeaPieces")

type Model = PlantShapes.Model

local piece = PlantShapes.piece
local branch = SeaPieces.branch

local BLACK = { 28, 26, 28 }

-- A maya, the small brown bird with a dark head. Its feet are at 0.
local function bird(): Model
	local model: Model = {
		piece("Oval", { 0.62, 0.62, 1.15 }, { 150, 92, 54 }, 0.55),
		piece("Oval", { 0.5, 0.5, 0.8 }, { 206, 176, 136 }, 0.46, 0.1),
	}
	branch(model, { 0, 0.86, -0.36 }, { 0, 0.92, -0.76 }, 0.4, { 62, 40, 34 })
	branch(model, { 0, 0.86, -0.72 }, { 0, 0.82, -1 }, 0.14, { 196, 190, 184 })
	branch(model, { 0, 0.6, 0.45 }, { 0, 0.72, 1.12 }, 0.24, { 104, 66, 44 })
	for _, side in { -1, 1 } do
		branch(model, { side * 0.13, 0, 0 }, { side * 0.13, 0.32, 0.04 }, 0.07, { 120, 90, 70 })
	end
	return model
end

-- A pale ghost crab, much smaller than the alimasag that players catch. Its claws are at the front.
local function crab(): Model
	local shell, light = { 226, 190, 146 }, { 246, 226, 194 }
	local model: Model = {
		piece("Oval", { 1, 0.42, 0.78 }, shell, 0.42),
		piece("Oval", { 0.7, 0.26, 0.5 }, light, 0.55),
	}
	for _, side in { -1, 1 } do
		for leg = -1, 1 do
			local z = leg * 0.22 + 0.06
			branch(model, { side * 0.4, 0.42, z }, { side * 0.76, 0.52, z * 1.5 }, 0.1, shell)
			branch(model, { side * 0.76, 0.52, z * 1.5 }, { side * 1, 0, z * 1.8 }, 0.08, light)
		end
		branch(model, { side * 0.36, 0.4, -0.26 }, { side * 0.5, 0.36, -0.62 }, 0.14, shell)
		branch(model, { side * 0.5, 0.36, -0.58 }, { side * 0.26, 0.4, -0.82 }, 0.2, light)
		branch(model, { side * 0.16, 0.52, -0.3 }, { side * 0.18, 0.86, -0.34 }, 0.1, BLACK)
	end
	return model
end

local function dragonfly(): Model
	local blue, dark = { 48, 158, 206 }, { 24, 74, 110 }
	local model: Model = {}
	branch(model, { 0, 0, -0.1 }, { 0, 0, 0.98 }, 0.1, blue)
	branch(model, { 0, 0, -0.42 }, { 0, 0, -0.04 }, 0.22, dark)
	branch(model, { -0.16, 0.02, -0.5 }, { 0.16, 0.02, -0.5 }, 0.2, { 190, 66, 50 })
	return model
end

local function bat(): Model
	local fur, ear = { 58, 48, 52 }, { 92, 70, 72 }
	local model: Model = { piece("Oval", { 0.6, 0.6, 1.1 }, fur, 0) }
	branch(model, { 0, 0.08, -0.4 }, { 0, 0.1, -0.76 }, 0.42, fur)
	for _, side in { -1, 1 } do
		branch(model, { side * 0.14, 0.22, -0.56 }, { side * 0.2, 0.56, -0.52 }, 0.15, ear)
	end
	return model
end

-- A small silver fish that jumps out of the water.
local function jumper(): Model
	local model: Model = {}
	SeaPieces.body(model, 0.42, 0.72, 2, { 92, 122, 128 }, { 224, 232, 226 })
	SeaPieces.tail(model, 0.82, 0.7, { 142, 158, 150 })
	table.insert(
		model,
		PieceTurns.piece(
			"Block",
			{ 0.08, 0.34, 0.7 },
			{ 112, 136, 136 },
			{ 0, 0.38, 0.05 },
			PieceTurns.turnX(8)
		)
	)
	table.insert(model, piece("Block", { 0.4, 0.13, 0.13 }, BLACK, 0.08, 0.68))
	return model
end

return {
	Bird = bird(),
	Crab = crab(),
	Dragonfly = dragonfly(),
	Bat = bat(),
	Jumper = jumper(),
} :: { [string]: Model }
