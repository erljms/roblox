--!strict
-- The parts of the merchant's small, lively dog: tan and cream, with pointed ears, a curly tail and a blue
-- collar. DogRig moves it.

local CampParts = require("./CampParts")
local DogParts = require("./DogParts")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

local pen = DogParts.pen

local TAN, DARK_TAN = { 222, 146, 72 }, { 186, 112, 54 }
local CREAM = { 250, 230, 196 }
local EAR = { 236, 176, 150 }
local SIDES = { -1, 1 }
-- Where its face is flat.
local FRONT = 1.3
-- The round parts of its body share this height, so their edges are even rings.
local MIDDLE = 1.13

local joints: DogParts.Joints = {
	hips = { 0, 0.85, -0.55 },
	shoulders = { 0, 0.85, 0.52 },
	side = 0.24,
	neck = { 0, 1.25, 0.5 },
	head = { 0, 1.68, 0.76 },
	tail = { 0, 1.42, -0.78 },
	paw = 0.11,
}

local function body(): Model
	local model: Model = {}
	local draw = pen(model, joints.hips)
	local function ring(from: number, to: number, width: number, color: { number })
		draw.pole({ 0, MIDDLE, from }, { 0, MIDDLE, to }, width, color)
	end
	ring(-0.92, -0.74, 0.6, TAN)
	ring(-0.78, 0.48, 0.84, TAN)
	ring(0.45, 0.74, 0.8, CREAM)
	return model
end

local function neck(): Model
	local model: Model = {}
	local draw = pen(model, joints.neck)
	draw.pole({ 0, 1.12, 0.42 }, { 0, 1.75, 0.8 }, 0.64, TAN)
	draw.pole({ 0, 1.4, 0.59 }, { 0, 1.5, 0.65 }, 0.77, CampParts.colors.BLUE)
	draw.box({ 0.15, 0.17, 0.08 }, CampParts.colors.YELLOW, { 0, 1.24, 1 }, 0, -25)
	return model
end

local function head(): Model
	local model: Model = {}
	local draw = pen(model, joints.head)
	draw.pole({ 0, 1.88, 0.55 }, { 0, 1.88, 1.24 }, 0.98, TAN)
	draw.pole({ 0, 1.87, 1.2 }, { 0, 1.87, FRONT }, 0.88, TAN)
	draw.pole({ 0, 1.72, 1.2 }, { 0, 1.71, 1.6 }, 0.42, CREAM)
	draw.box({ 0.17, 0.13, 0.12 }, DogParts.NOSE, { 0, 1.83, 1.59 })
	for _, side in SIDES do
		-- Cream cheeks, and a spot over each eye.
		draw.disc(0.36, CREAM, side * 0.27, 1.69, FRONT, 0.06)
		draw.disc(0.12, CREAM, side * 0.2, 2.14, FRONT, 0.06)
		draw.triangle(
			{ side * 0.14, 2.26, 0.98 },
			{ side * 0.46, 2.08, 0.94 },
			{ side * 0.41, 2.6, 0.9 },
			TAN,
			0.2
		)
		draw.triangle(
			{ side * 0.22, 2.28, 1.09 },
			{ side * 0.41, 2.18, 1.06 },
			{ side * 0.39, 2.48, 1.02 },
			EAR,
			0.06
		)
	end
	return model
end

-- An open, smiling mouth. It opens more for a bark.
local function mouth(model: Model, open: number, hasTongue: boolean)
	local draw = pen(model, joints.head)
	draw.box({ 0.27, 0.08 + open, 0.32 }, DogParts.MOUTH, { 0, 1.52 - open / 2, 1.42 })
	draw.box({ 0.24, 0.07, 0.28 }, CREAM, { 0, 1.47 - open, 1.41 })
	for _, side in SIDES do
		draw.box(
			{ 0.05, 0.16, 0.06 },
			DogParts.MOUTH,
			{ side * 0.24, 1.58, 1.33 },
			0,
			0,
			side * -34
		)
	end
	if hasTongue then
		draw.box({ 0.16, 0.05, 0.22 }, DogParts.TONGUE, { 0, 1.52 - open, 1.53 })
		draw.box({ 0.16, 0.18, 0.05 }, DogParts.TONGUE, { 0, 1.44 - open, 1.63 })
	end
end

local function eyes(model: Model)
	local draw = pen(model, joints.head)
	for _, side in SIDES do
		draw.disc(0.16, DogParts.EYE, side * 0.23, 1.96, FRONT + 0.02, 0.1)
	end
end

local function face(): Model
	local model: Model = {}
	eyes(model)
	mouth(model, 0.03, true)
	return model
end

local function barking(): Model
	local model: Model = {}
	eyes(model)
	mouth(model, 0.16, false)
	return model
end

local function leg(top: number, color: { number }, wide: number): Model
	local model: Model = {}
	local draw = pen(model, { 0, joints.hips[2], 0 })
	draw.pole({ 0, 0.55, 0 }, { 0, top, 0 }, wide, color)
	draw.pole({ 0, 0.1, 0 }, { 0, 0.65, 0 }, 0.25, color)
	draw.box({ 0.27, 0.18, 0.36 }, CREAM, { 0, 0.09, 0.04 })
	draw.pole({ 0, 0.12, 0 }, { 0, 0.3, 0 }, 0.265, CREAM)
	return model
end

-- Curls up over its back, with a cream tip.
local function tail(): Model
	local model: Model = {}
	local draw = pen(model, joints.tail)
	draw.pole({ 0, 1.35, -0.78 }, { 0, 1.68, -0.98 }, 0.22, TAN)
	draw.pole({ 0, 1.64, -0.98 }, { 0, 1.93, -0.86 }, 0.26, TAN)
	draw.pole({ 0, 1.91, -0.89 }, { 0, 1.96, -0.62 }, 0.26, DARK_TAN)
	draw.pole({ 0, 1.97, -0.66 }, { 0, 1.78, -0.5 }, 0.22, CREAM)
	return model
end

local SmallDogShape: DogParts.Dog = {
	name = "SmallDog",
	models = {
		SmallDogBody = body(),
		SmallDogNeck = neck(),
		SmallDogHead = head(),
		SmallDogFace = face(),
		SmallDogFaceBark = barking(),
		SmallDogFrontLeg = leg(1.05, TAN, 0.27),
		SmallDogBackLeg = leg(1.12, DARK_TAN, 0.36),
		SmallDogTail = tail(),
	},
	joints = joints,
	stride = 2.6,
	lieDrop = 0.66,
	sitDrop = 0.58,
}

return SmallDogShape
