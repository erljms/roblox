--!strict
-- The parts of the watchman on the siren tower, in the uniform of a barangay tanod. The joints are where
-- PeopleRig wants them, the same as in MerchantShape, so he can move like the merchant. When a typhoon comes he
-- uses the merchant's worried face.

local CampParts = require("./CampParts")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

local joint = CampParts.joint
local box, can, pole = CampParts.box, CampParts.can, CampParts.pole

-- Heights are measured from the ground, as if he stands up straight.
local HIPS, NECK = joint(0, 2, 0), joint(0, 4.1, 0)
local SHOULDER, HIP = joint(0, 3.7, 0), joint(0, 2, 0)
local KNEE, HAND = joint(0, 1, 0), joint(0, 0, 0)

local SKIN = { 214, 158, 116 }
local HAIR = CampParts.colors.HAIR
local NAVY, DARK_NAVY = { 40, 54, 88 }, { 28, 38, 64 }
local VEST, STRIPE = { 236, 116, 40 }, { 236, 236, 170 }
local BLACK, GREY = { 38, 36, 40 }, { 120, 124, 130 }
local SIDES = { -1, 1 }

-- From the axle to the grip of the siren's handle.
local CRANK_RADIUS = 0.36
-- How far the grip sticks out to the side, and its middle, where the hand holds it.
local GRIP_LENGTH = 0.8

local function torso(): Model
	local model: Model = {}
	box(model, HIPS, { 1.86, 2, 0.98 }, NAVY, { 0, 3, 0 })
	box(model, HIPS, { 1.94, 0.28, 1.06 }, BLACK, { 0, 2.12, 0 })
	box(model, HIPS, { 0.36, 0.3, 0.08 }, GREY, { 0, 2.12, 0.56 })
	-- An orange vest that is open in front, with pale stripes.
	for _, side in SIDES do
		box(model, HIPS, { 0.72, 1.7, 0.14 }, VEST, { side * 0.6, 3.16, 0.54 })
		box(model, HIPS, { 0.14, 1.7, 1.14 }, VEST, { side * 0.96, 3.16, 0 })
		box(model, HIPS, { 0.76, 0.2, 0.05 }, STRIPE, { side * 0.6, 2.8, 0.63 })
	end
	box(model, HIPS, { 2.02, 1.7, 0.14 }, VEST, { 0, 3.16, -0.54 })
	box(model, HIPS, { 2.04, 0.2, 0.05 }, STRIPE, { 0, 2.8, -0.63 })
	box(model, HIPS, { 1, 0.24, 1.02 }, DARK_NAVY, { 0, 4.02, 0 })
	-- A two-way radio and a flashlight on his belt.
	box(model, HIPS, { 0.3, 0.6, 0.3 }, BLACK, { -1.02, 2.2, 0.3 })
	box(model, HIPS, { 0.08, 0.5, 0.08 }, BLACK, { -1.1, 2.7, 0.3 })
	return model
end

local function head(): Model
	local model: Model = {}
	can(model, NECK, 1.24, 1.2, SKIN, { 0, 4.12, 0 })
	box(model, NECK, { 0.8, 0.16, 0.7 }, SKIN, { 0, 4.12, 0.12 })
	box(model, NECK, { 1.3, 0.7, 0.7 }, HAIR, { 0, 4.85, -0.32 })
	for _, side in SIDES do
		box(model, NECK, { 0.12, 0.4, 0.4 }, HAIR, { side * 0.6, 5, 0.1 })
		box(model, NECK, { 0.16, 0.3, 0.24 }, SKIN, { side * 0.66, 4.68, 0 })
	end
	return model
end

-- Watchful, with a mustache. Made like the faces in MerchantFaces.
local function calmFace(): Model
	local model: Model = {}
	for _, side in SIDES do
		box(model, NECK, { 0.18, 0.24, 0.08 }, HAIR, { side * 0.24, 4.77, 0.6 })
		box(model, NECK, { 0.07, 0.09, 0.05 }, STRIPE, { side * 0.24 + 0.03, 4.82, 0.645 })
		box(model, NECK, { 0.28, 0.07, 0.07 }, HAIR, { side * 0.26, 4.99, 0.58 })
		box(model, NECK, { 0.24, 0.1, 0.1 }, HAIR, { side * 0.11, 4.52, 0.64 }, 0, 0, side * -14)
	end
	box(model, NECK, { 0.22, 0.06, 0.06 }, { 160, 84, 70 }, { 0, 4.38, 0.615 })
	return model
end

-- A cap, in the place of the merchant's hat.
local function cap(): Model
	local model: Model = {}
	can(model, NECK, 1.42, 0.3, NAVY, { 0, 5.14, -0.02 })
	can(model, NECK, 1.26, 0.22, NAVY, { 0, 5.42, -0.02 })
	can(model, NECK, 0.2, 0.1, DARK_NAVY, { 0, 5.62, -0.02 })
	box(model, NECK, { 1.1, 0.1, 0.75 }, DARK_NAVY, { 0, 5.2, 0.86 }, 0, 8)
	box(model, NECK, { 0.4, 0.24, 0.08 }, STRIPE, { 0, 5.32, 0.68 })
	return model
end

local function arm(): Model
	local model: Model = {}
	box(model, SHOULDER, { 0.86, 0.95, 0.9 }, NAVY, { 0, 3.65, 0 })
	box(model, SHOULDER, { 0.9, 0.14, 0.94 }, VEST, { 0, 3.2, 0 })
	box(model, SHOULDER, { 0.7, 1.5, 0.72 }, SKIN, { 0, 2.5, 0 })
	return model
end

local function thigh(): Model
	local model: Model = {}
	box(model, HIP, { 0.92, 1.1, 0.92 }, DARK_NAVY, { 0, 1.5, 0 })
	return model
end

-- From the knee down.
local function shin(): Model
	local model: Model = {}
	box(model, KNEE, { 0.88, 0.9, 0.9 }, DARK_NAVY, { 0, 0.85, 0 })
	box(model, KNEE, { 0.96, 0.4, 0.98 }, BLACK, { 0, 0.4, 0 })
	box(model, KNEE, { 0.98, 0.24, 1.35 }, BLACK, { 0, 0.12, 0.18 })
	return model
end

-- Held in the right hand, which is on their right side.
local function binoculars(): Model
	local model: Model = {}
	for _, side in SIDES do
		local x = -0.36 + side * 0.24
		pole(model, HAND, { x, 0, -0.28 }, { x, 0, 0.2 }, 0.3, BLACK)
		pole(model, HAND, { x, 0, 0.2 }, { x, 0, 0.62 }, 0.44, BLACK)
		pole(model, HAND, { x, 0, 0.62 }, { x, 0, 0.68 }, 0.34, CampParts.colors.SCREEN)
	end
	box(model, HAND, { 0.3, 0.14, 0.4 }, GREY, { -0.36, 0.02, 0.1 })
	return model
end

-- The handle of the siren, around its axle. It hangs down at 0 degrees.
local function crank(): Model
	local model: Model = {}
	pole(model, HAND, { -0.06, 0, 0 }, { 0.1, 0, 0 }, 0.36, GREY)
	box(model, HAND, { 0.12, CRANK_RADIUS + 0.2, 0.16 }, GREY, { 0.06, -CRANK_RADIUS / 2, 0 })
	pole(
		model,
		HAND,
		{ 0.06, -CRANK_RADIUS, 0 },
		{ GRIP_LENGTH, -CRANK_RADIUS, 0 },
		0.2,
		CampParts.colors.WOOD
	)
	return model
end

return {
	CRANK_RADIUS = CRANK_RADIUS,
	GRIP_LENGTH = GRIP_LENGTH,
	models = {
		Torso = torso(),
		Head = head(),
		Hat = cap(),
		FaceCalm = calmFace(),
		-- Used for both arms, and for both legs.
		Arm = arm(),
		Thigh = thigh(),
		Shin = shin(),
		Binoculars = binoculars(),
		Crank = crank(),
	} :: { [string]: Model },
}
