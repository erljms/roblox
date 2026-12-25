--!strict
-- The faces of the merchant, and which one belongs to a day. A face is a few flat blocks on the front of the
-- head, so changing it only swaps one small model.

local CampParts = require("./CampParts")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

-- Turns with the neck: see MerchantShape.
local FRAME = CampParts.joint(0, 4.1, 0)
local HAIR = CampParts.colors.HAIR
local LID = { 190, 134, 96 }
local LIP = { 160, 58, 52 }
local MOUTH = { 96, 34, 36 }
local BLUSH = { 232, 132, 112 }
local SWEAT = { 150, 205, 226 }
local WHITE = CampParts.colors.WHITE
local SIDES = { -1, 1 }

-- One for every day, in this order. Worried isn't here: it is for when the siren sounds.
local DAILY = { "FaceCheerful", "FaceWinking", "FaceShy", "FaceSleepy", "FaceGrumpy" }
local WORRIED = "FaceWorried"

local function flat(
	model: Model,
	size: { number },
	color: { number },
	at: CampParts.Point,
	roll: number?,
	yaw: number?
)
	CampParts.box(model, FRAME, size, color, at, yaw, 0, roll)
end

-- `shine` is where the white spot is, so it shows where the eye looks.
local function eye(model: Model, side: number, height: number, shine: { number })
	local x = side * 0.24
	flat(model, { 0.19, height, 0.08 }, HAIR, { x, 4.78, 0.6 })
	flat(model, { 0.07, 0.1, 0.05 }, WHITE, { x + shine[1], 4.78 + shine[2], 0.645 })
end

-- Bent like a roof if `roll` is below 0, or like a V.
local function closedEye(model: Model, side: number, roll: number, y: number)
	for _, half in SIDES do
		local x = side * 0.24 + half * 0.063
		flat(model, { 0.15, 0.06, 0.07 }, HAIR, { x, y, 0.61 }, half * roll)
	end
end

-- `roll` above 0 lifts the outer end, which looks angry.
local function brow(model: Model, side: number, roll: number, y: number, width: number?)
	flat(model, { width or 0.24, 0.06, 0.07 }, HAIR, { side * 0.27, y, 0.58 }, side * roll)
end

local function blush(model: Model, width: number, height: number)
	for _, side in SIDES do
		flat(model, { width, height, 0.05 }, BLUSH, { side * 0.4, 4.56, 0.5 }, 0, side * 38)
	end
end

-- Smiles if `roll` is above 0.
local function mouth(model: Model, roll: number, width: number, y: number, x: number?)
	local middle = x or 0
	flat(model, { width, 0.06, 0.06 }, LIP, { middle, y, 0.615 })
	for _, side in SIDES do
		local at = { middle + side * (width / 2 + 0.04), y + math.sign(roll) * 0.035, 0.61 }
		flat(model, { 0.13, 0.06, 0.06 }, LIP, at, side * roll)
	end
end

local function cheerful(): Model
	local model: Model = {}
	for _, side in SIDES do
		closedEye(model, side, -34, 4.79)
		brow(model, side, -8, 5.03)
	end
	blush(model, 0.2, 0.12)
	flat(model, { 0.42, 0.09, 0.06 }, WHITE, { 0, 4.5, 0.62 })
	flat(model, { 0.42, 0.07, 0.06 }, MOUTH, { 0, 4.43, 0.615 })
	flat(model, { 0.3, 0.08, 0.06 }, MOUTH, { 0, 4.37, 0.61 })
	flat(model, { 0.18, 0.05, 0.05 }, BLUSH, { 0, 4.37, 0.63 })
	return model
end

local function winking(): Model
	local model: Model = {}
	eye(model, -1, 0.3, { 0.04, 0.07 })
	brow(model, -1, 14, 5.06)
	closedEye(model, 1, 30, 4.77)
	brow(model, 1, -4, 4.99)
	blush(model, 0.18, 0.1)
	mouth(model, 30, 0.16, 4.42, 0.05)
	flat(model, { 0.13, 0.12, 0.05 }, BLUSH, { 0.09, 4.355, 0.63 })
	return model
end

local function shy(): Model
	local model: Model = {}
	for _, side in SIDES do
		eye(model, side, 0.27, { -0.05, -0.06 })
		brow(model, side, -18, 5.03, 0.2)
	end
	blush(model, 0.3, 0.17)
	mouth(model, 34, 0.05, 4.43)
	return model
end

local function sleepy(): Model
	local model: Model = {}
	for _, side in SIDES do
		local x = side * 0.24
		flat(model, { 0.21, 0.12, 0.08 }, HAIR, { x, 4.71, 0.6 })
		flat(model, { 0.27, 0.15, 0.08 }, LID, { x, 4.83, 0.6 })
		flat(model, { 0.27, 0.05, 0.09 }, HAIR, { x, 4.76, 0.605 })
		brow(model, side, -6, 5.02)
	end
	flat(model, { 0.15, 0.15, 0.05 }, MOUTH, { 0, 4.42, 0.62 })
	return model
end

local function grumpy(): Model
	local model: Model = {}
	for _, side in SIDES do
		eye(model, side, 0.2, { -0.03, 0.02 })
		brow(model, side, 22, 4.96, 0.3)
	end
	mouth(model, -32, 0.18, 4.46)
	return model
end

local function worried(): Model
	local model: Model = {}
	for _, side in SIDES do
		eye(model, side, 0.33, { 0.03, 0.08 })
		brow(model, side, -24, 5.05)
	end
	mouth(model, -26, 0.1, 4.45)
	flat(model, { 0.09, 0.17, 0.05 }, SWEAT, { 0.44, 4.78, 0.5 }, 0, 35)
	return model
end

local models: { [string]: Model } = {
	FaceCheerful = cheerful(),
	FaceWinking = winking(),
	FaceShy = shy(),
	FaceSleepy = sleepy(),
	FaceGrumpy = grumpy(),
	FaceWorried = worried(),
}

local MerchantFaces = {
	models = models,
}

-- The name of the face to show. Days count from 1.
function MerchantFaces.pick(day: number, isLeaving: boolean): string
	if isLeaving then
		return WORRIED
	end
	return DAILY[(day - 1) % #DAILY + 1]
end

return MerchantFaces
