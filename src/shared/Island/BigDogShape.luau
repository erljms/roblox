--!strict
-- The parts of the merchant's big, calm, heavy dog: white and brown, with a saddle, bags and a rolled blanket. Its back
-- is as high as a player's chest. DogRig moves it.

local CampParts = require("./CampParts")
local DogParts = require("./DogParts")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

local colors = CampParts.colors
local pen = DogParts.pen

local WHITE, SHADE = { 240, 232, 218 }, { 220, 208, 190 }
local BROWN, DARK = { 170, 94, 50 }, { 84, 52, 42 }
local PATCH = { 150, 92, 58 }
local EAR = { 70, 43, 36 }
local BROW = { 206, 150, 100 }
local LEATHER, DARK_LEATHER = { 110, 70, 46 }, { 74, 50, 40 }
local SIDES = { -1, 1 }
-- Where its face is flat.
local FRONT = 3
-- The round parts of its body share this height, so their edges are even rings.
local MIDDLE = 2.55

local joints: DogParts.Joints = {
	hips = { 0, 1.75, -1.35 },
	shoulders = { 0, 1.75, 1.3 },
	side = 0.62,
	neck = { 0, 2.8, 1.3 },
	head = { 0, 3.8, 1.95 },
	tail = { 0, 2.9, -2 },
	paw = 0.3,
}

local moving: DogParts.Face = {
	jaw = { 0, 3.22, 2.86 },
	ear = { 0.84, 4.6, 2.1 },
	tongueSlide = 0.62,
	browLift = 1.4,
	blinkEvery = 5.7,
	cheeks = { smile = -0.12, blink = -0.045, asleep = 0.06 },
}

local function body(): Model
	local model: Model = {}
	local draw = pen(model, joints.hips)
	local function ring(from: number, to: number, width: number, color: { number })
		draw.pole({ 0, MIDDLE, from }, { 0, MIDDLE, to }, width, color)
	end
	-- Narrower at both ends, so it looks round.
	ring(-2.25, -2.05, 1.4, BROWN)
	ring(-2.1, -1.85, 1.85, BROWN)
	ring(-1.9, 0.7, 2.15, BROWN)
	ring(0.65, 1.8, 2.22, WHITE)
	ring(1.75, 2.05, 1.85, WHITE)
	return model
end

local function neck(): Model
	local model: Model = {}
	local draw = pen(model, joints.neck)
	-- The collar lies free of the chest, so its edge is even all around. It has a bell in front.
	draw.pole({ 0, 2.5, 1.09 }, { 0, 3.9, 2.02 }, 1.6, WHITE)
	draw.pole({ 0, 3.32, 1.63 }, { 0, 3.52, 1.765 }, 1.8, colors.BLUE)
	draw.box({ 0.32, 0.36, 0.28 }, colors.YELLOW, { 0, 2.74, 2.5 }, 0, -20)
	return model
end

-- The eyes, and the inside of its smiling mouth under the snout. The rest of its face moves.
local function face(model: Model)
	local draw = pen(model, joints.head)
	draw.box({ 0.66, 0.2, 0.5 }, DogParts.MOUTH, { 0, 3.24, 3.09 })
	for _, side in SIDES do
		draw.disc(0.4, DogParts.EYE, side * 0.42, 4.22, FRONT + 0.03, 0.1)
		-- The corners of its mouth go up.
		draw.box(
			{ 0.1, 0.5, 0.12 },
			DogParts.MOUTH,
			{ side * 0.52, 3.42, FRONT + 0.02 },
			0,
			0,
			side * -38
		)
	end
end

local function head(): Model
	local model: Model = {}
	local draw = pen(model, joints.head)
	draw.pole({ 0, 4.02, 1.4 }, { 0, 4.02, 1.65 }, 1.45, DARK)
	draw.pole({ 0, 4.02, 1.6 }, { 0, 4.02, 2.75 }, 1.76, DARK)
	draw.pole({ 0, 4.02, 2.7 }, { 0, 4.02, FRONT }, 1.62, WHITE)
	-- The white stripe over its head.
	draw.box({ 0.38, 0.08, 1.05 }, WHITE, { 0, 4.88, 2.2 })
	for _, side in SIDES do
		draw.disc(0.64, PATCH, side * 0.43, 4.27, FRONT, 0.06)
	end
	-- A broad, short snout.
	draw.pole({ 0, 3.68, 2.9 }, { 0, 3.68, 3.55 }, 0.96, WHITE)
	draw.box({ 0.42, 0.28, 0.2 }, DogParts.NOSE, { 0, 3.94, 3.53 })
	face(model)
	return model
end

-- Drawn at the height of the eyes, which they cover: see DogFace.
local function cheeks(): Model
	local model: Model = {}
	local draw = pen(model, joints.head)
	for _, side in SIDES do
		draw.disc(0.4, PATCH, side * 0.42, 4.22, FRONT + 0.05, 0.1)
	end
	return model
end

-- Raised brows.
local function brows(): Model
	local model: Model = {}
	local draw = pen(model, joints.head)
	for _, side in SIDES do
		for _, half in SIDES do
			local at = { side * 0.42 + half * 0.075, 4.53, FRONT + 0.06 }
			draw.box({ 0.17, 0.07, 0.1 }, BROW, at, 0, 0, half * -20)
		end
	end
	return model
end

local function jaw(): Model
	local model: Model = {}
	local draw = pen(model, moving.jaw)
	draw.box({ 0.62, 0.1, 0.52 }, DogParts.MOUTH, { 0, 3.19, 3.1 })
	draw.box({ 0.6, 0.14, 0.54 }, SHADE, { 0, 3.1, 3.1 })
	return model
end

local function tongue(): Model
	local model: Model = {}
	local draw = pen(model, moving.jaw)
	draw.box({ 0.36, 0.08, 0.44 }, DogParts.TONGUE, { 0, 3.24, 3.34 })
	draw.box({ 0.36, 0.38, 0.08 }, DogParts.TONGUE, { 0, 3.09, 3.56 })
	return model
end

-- Soft, and hanging down.
local function ear(side: number): Model
	local model: Model = {}
	local draw = pen(model, { side * moving.ear[1], moving.ear[2], moving.ear[3] })
	draw.box({ 0.24, 1.15, 0.78 }, EAR, { side * 0.98, 4.05, 2.1 }, 0, 0, side * 14)
	return model
end

local function paw(model: Model)
	local draw = pen(model, { 0, joints.hips[2], 0 })
	draw.box({ 0.86, 0.36, 0.96 }, WHITE, { 0, 0.18, 0.06 })
	for _, side in SIDES do
		draw.box({ 0.05, 0.14, 0.06 }, SHADE, { side * 0.14, 0.14, 0.54 })
	end
end

local function frontLeg(): Model
	local model: Model = {}
	paw(model)
	pen(model, { 0, joints.shoulders[2], 0 }).pole({ 0, 0.3, 0 }, { 0, 2.3, 0 }, 0.8, WHITE)
	return model
end

local function backLeg(): Model
	local model: Model = {}
	paw(model)
	-- A strong thigh in the color of its back.
	local draw = pen(model, { 0, joints.hips[2], 0 })
	draw.pole({ 0, 0.3, 0 }, { 0, 1.25, 0 }, 0.8, WHITE)
	draw.pole({ 0, 1.2, 0 }, { 0, 2.5, 0 }, 1.06, BROWN)
	return model
end

-- Bushy, and hanging down.
local function tail(): Model
	local model: Model = {}
	local draw = pen(model, joints.tail)
	draw.pole({ 0, 2.95, -1.9 }, { 0, 2.55, -2.6 }, 0.5, BROWN)
	draw.pole({ 0, 2.66, -2.5 }, { 0, 1.95, -2.86 }, 0.5, BROWN)
	draw.pole({ 0, 1.99, -2.84 }, { 0, 1.6, -3.04 }, 0.42, WHITE)
	return model
end

local function saddle(): Model
	local model: Model = {}
	local draw = pen(model, joints.hips)
	-- The straps around its belly and its chest.
	draw.pole({ 0, MIDDLE, -1 }, { 0, MIDDLE, -0.76 }, 2.24, DARK_LEATHER)
	draw.pole({ 0, MIDDLE, 0.36 }, { 0, MIDDLE, 0.6 }, 2.24, DARK_LEATHER)
	draw.pole({ 0, MIDDLE, 1.28 }, { 0, MIDDLE, 1.46 }, 2.31, DARK_LEATHER)
	-- A blanket that follows its round back, under the leather seat.
	for index = -1, 1 do
		local turn = math.rad(index * 48)
		local x, y = math.sin(turn), math.cos(turn)
		local at = { x * 1.12, MIDDLE + y * 1.12, -0.2 }
		draw.box({ 1.02, 0.12, 1.9 }, colors.TEAL, at, 0, 0, index * -48)
	end
	for _, side in SIDES do
		draw.box({ 0.14, 0.12, 1.92 }, colors.CREAM, { side * 1.16, 2.94, -0.2 }, 0, 0, side * -48)
		-- Bags with a flap and a buckle.
		draw.box({ 0.52, 0.84, 1.06 }, LEATHER, { side * 1.36, 2.42, -0.2 })
		draw.box({ 0.58, 0.34, 1.12 }, DARK_LEATHER, { side * 1.36, 2.72, -0.2 })
		draw.box({ 0.08, 0.18, 0.2 }, colors.YELLOW, { side * 1.66, 2.52, -0.2 })
	end
	draw.box({ 1.05, 0.2, 1.3 }, LEATHER, { 0, 3.8, 0 })
	draw.box({ 1, 0.42, 0.2 }, DARK_LEATHER, { 0, 3.98, -0.62 }, 0, -14)
	draw.box({ 0.55, 0.32, 0.2 }, DARK_LEATHER, { 0, 3.94, 0.62 }, 0, 14)
	-- The rolled blanket, and a bottle in front of one bag.
	draw.pole({ -1.1, 3.92, -1.2 }, { 1.1, 3.92, -1.2 }, 0.7, colors.YELLOW)
	for _, side in SIDES do
		draw.pole({ side * 0.56, 3.92, -1.2 }, { side * 0.74, 3.92, -1.2 }, 0.76, DARK_LEATHER)
		draw.pole(
			{ side * 1.08, 3.92, -1.2 },
			{ side * 1.14, 3.92, -1.2 },
			0.38,
			colors.DARK_YELLOW
		)
	end
	draw.pole({ 1.32, 2.12, 0.58 }, { 1.32, 2.82, 0.58 }, 0.36, colors.ORANGE)
	draw.pole({ 1.32, 2.82, 0.58 }, { 1.32, 3, 0.58 }, 0.2, colors.CREAM)
	return model
end

-- What the merchant loads on it before a storm: the cloth and poles of the tents, and sacks with goods.
local function packs(): Model
	local model: Model = {}
	local draw = pen(model, joints.hips)
	draw.pole({ -1.45, 4.3, 0.25 }, { 1.45, 4.3, 0.25 }, 0.74, colors.RED)
	draw.pole({ -1.35, 4.3, -0.44 }, { 1.35, 4.3, -0.44 }, 0.68, colors.RUST)
	draw.pole({ -1.25, 4.78, -0.1 }, { 1.25, 4.78, -0.1 }, 0.58, colors.CREAM)
	for _, side in SIDES do
		draw.box({ 0.14, 0.95, 1.5 }, colors.ROPE, { side * 0.74, 4.38, -0.08 })
		draw.pole({ side * 0.2, 5.12, -1.7 }, { side * 0.2, 5.12, 1.2 }, 0.16, colors.POLE)
		draw.box({ 0.5, 0.95, 0.85 }, colors.DARK_CREAM, { side * 1.32, 2.6, -1.25 })
		draw.box({ 0.56, 0.1, 0.9 }, colors.ROPE, { side * 1.32, 2.85, -1.25 })
	end
	return model
end

local BigDogShape: DogParts.Dog = {
	name = "BigDog",
	models = {
		BigDogBody = body(),
		BigDogNeck = neck(),
		BigDogHead = head(),
		BigDogBrows = brows(),
		BigDogCheeks = cheeks(),
		BigDogJaw = jaw(),
		BigDogTongue = tongue(),
		BigDogEarLeft = ear(-1),
		BigDogEarRight = ear(1),
		BigDogFrontLeg = frontLeg(),
		BigDogBackLeg = backLeg(),
		BigDogTail = tail(),
		BigDogSaddle = saddle(),
		BigDogPacks = packs(),
	},
	joints = joints,
	face = moving,
	stride = 3.4,
	lieDrop = 1.42,
	sitDrop = 1.3,
}

return BigDogShape
