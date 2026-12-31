--!strict
-- One paw print in mud, for the trail of the merchant's lost dog. It is bigger than the real paw, so players can
-- follow it on a phone. It points along +z and lies on the ground.

local DogParts = require("./DogParts")
local PlantShapes = require("./PlantShapes")

local MUD = { 74, 50, 34 }
-- Goes into the ground, so no gap shows on a bumpy place.
local BOTTOM, TOP = -0.25, 0.06
-- { width, x, z }: the pad first, and then the toes.
local ROUNDS = {
	{ 0.62, 0, -0.16 },
	{ 0.27, -0.36, 0.22 },
	{ 0.29, -0.13, 0.44 },
	{ 0.29, 0.13, 0.44 },
	{ 0.27, 0.36, 0.22 },
}

local model: PlantShapes.Model = {}
local draw = DogParts.pen(model, { 0, 0, 0 })
for _, round in ROUNDS do
	draw.pole({ round[2], BOTTOM, round[3] }, { round[2], TOP, round[3] }, round[1], MUD)
end

return { models = { PawPrint = model } }
