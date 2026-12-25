--!strict
-- The faces of the merchant's pig: a few flat blocks on the front of its head. Changing its face only swaps
-- one small model.

local CampParts = require("./CampParts")
local PigShape = require("./PigShape")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

local SCALE = PigShape.scale
local neck = PigShape.joints.head
-- Turns with the head.
local FRAME = CampParts.joint(neck[1], neck[2], neck[3])
local EYE = { 52, 36, 38 }
local LIP = { 150, 74, 78 }
local TONGUE = { 226, 98, 108 }
local BLUSH = { 240, 122, 122 }
local BROW = { 122, 66, 58 }
local PATCH = { 186, 112, 104 }
local MOUTH = { 100, 36, 44 }
local WHITE = CampParts.colors.WHITE
local SIDES = { -1, 1 }
-- Where the flat front of the head is, before scaling.
local FRONT = 2.71
-- Roblox parts can't be thinner than this.
local THINNEST = 0.05

local function flat(
	model: Model,
	size: { number },
	color: { number },
	at: CampParts.Point,
	roll: number?
)
	local real = {}
	for index, side in size do
		real[index] = math.max(side * SCALE, THINNEST)
	end
	local place = { at[1] * SCALE, at[2] * SCALE, at[3] * SCALE }
	CampParts.box(model, FRAME, real, color, place, 0, 0, roll)
end

-- A round spot on the front of the head, `thick` deep.
local function disc(
	model: Model,
	width: number,
	color: { number },
	x: number,
	y: number,
	thick: number,
	front: number?
)
	local z = (front or FRONT) * SCALE
	local half = thick * SCALE / 2
	local from, to = { x * SCALE, y * SCALE, z - half }, { x * SCALE, y * SCALE, z + half }
	CampParts.pole(model, FRAME, from, to, width * SCALE, color)
end

-- Sticks out a little, so it also shows from the side. The white spots make it shine.
local function openEye(model: Model, side: number)
	local x, y = side * 0.4, 2.2
	disc(model, 0.34, EYE, x, y, 0.18)
	disc(model, 0.13, WHITE, x + 0.06, y + 0.07, 0.05, FRONT + 0.09)
	disc(model, 0.07, WHITE, x - 0.07, y - 0.07, 0.05, FRONT + 0.09)
end

-- Bent like a roof if `roll` is below 0, which looks happy, or like a V, which looks asleep.
local function closedEye(model: Model, side: number, roll: number)
	for _, half in SIDES do
		local at = { side * 0.4 + half * 0.085, 2.2, FRONT }
		flat(model, { 0.21, 0.08, 0.14 }, EYE, at, half * roll)
	end
end

-- `roll` above 0 lifts the outer end.
local function brow(model: Model, side: number, y: number, roll: number)
	flat(model, { 0.24, 0.07, 0.12 }, BROW, { side * 0.36, y, FRONT }, side * roll)
end

-- Thicker than the patch, because they overlap.
local function blush(model: Model)
	for _, side in SIDES do
		disc(model, 0.2, BLUSH, side * 0.53, 1.88, 0.08)
	end
end

-- Wider than the snout, so its ends show beside it from above.
local function smile(model: Model, width: number)
	flat(model, { width, 0.07, 0.12 }, LIP, { 0, 1.46, FRONT })
	for _, side in SIDES do
		local x = side * (width / 2 + 0.08)
		flat(model, { 0.24, 0.07, 0.12 }, LIP, { x, 1.53, FRONT }, side * 42)
	end
end

local function openMouth(model: Model)
	smile(model, 0.5)
	flat(model, { 0.5, 0.12, 0.1 }, MOUTH, { 0, 1.41, FRONT })
	flat(model, { 0.36, 0.1, 0.1 }, MOUTH, { 0, 1.31, FRONT })
	flat(model, { 0.26, 0.09, 0.12 }, TONGUE, { 0, 1.31, FRONT })
end

local function patch(model: Model)
	disc(model, 0.56, PATCH, 0.4, 2.2, 0.06)
end

local function tuft(model: Model)
	for index, roll in { -28, 0, 28 } do
		local at = { (index - 2) * -0.1, 2.72, 2.5 }
		flat(model, { 0.1, 0.34, 0.1 }, BROW, at, roll)
	end
end

local function happy(): Model
	local model: Model = {}
	patch(model)
	for _, side in SIDES do
		openEye(model, side)
		brow(model, side, 2.47, -4)
	end
	blush(model)
	openMouth(model)
	flat(model, { 0.12, 0.09, 0.06 }, WHITE, { -0.12, 1.4, FRONT + 0.05 })
	tuft(model)
	return model
end

local function asleep(): Model
	local model: Model = {}
	patch(model)
	for _, side in SIDES do
		closedEye(model, side, 24)
		brow(model, side, 2.42, -4)
	end
	blush(model)
	smile(model, 0.3)
	tuft(model)
	return model
end

local PigFaces = {
	models = { PigFaceHappy = happy(), PigFaceAsleep = asleep() } :: { [string]: Model },
}

-- The face that fits what the pig is doing now.
function PigFaces.pick(activity: string): string
	return if activity == "Nap" then "PigFaceAsleep" else "PigFaceHappy"
end

return PigFaces
