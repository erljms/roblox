--!strict
-- The parts of the merchant at the shop camp, who is as tall as a player. Each part has its joint in the middle,
-- so PeopleRig can turn it there. The face is in MerchantFaces.

local CampParts = require("./CampParts")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

local colors, joint = CampParts.colors, CampParts.joint
local box, can, pole = CampParts.box, CampParts.can, CampParts.pole

-- Heights are measured from the ground, as if the merchant stands up straight.
local HIPS, NECK = joint(0, 2, 0), joint(0, 4.1, 0)
local SHOULDER, HIP = joint(0, 3.7, 0), joint(0, 2, 0)
local KNEE = joint(0, 1, 0)
local HAND = joint(0, 0, 0)

local SKIN = { 214, 158, 116 }
local TROUSERS = { 58, 74, 104 }
local BOOTS, DARK_BOOTS = { 52, 96, 82 }, { 38, 72, 62 }
local SHIRT = { 236, 226, 204 }
local HAIR = colors.HAIR
local SIDES = { -1, 1 }

-- The rings of the salakot, a wide woven hat: { width, height, how high it starts }
local HAT = {
	{ 2.6, 0.16, 5.24 },
	{ 2.15, 0.2, 5.38 },
	{ 1.7, 0.24, 5.56 },
	{ 1.05, 0.24, 5.78 },
	{ 0.45, 0.26, 6 },
}

local function arm(): Model
	local model: Model = {}
	box(model, SHOULDER, { 0.88, 1.55, 0.92 }, colors.YELLOW, { 0, 3.35, 0 })
	box(model, SHOULDER, { 0.96, 0.24, 0.98 }, colors.DARK_YELLOW, { 0, 2.55, 0 })
	box(model, SHOULDER, { 0.7, 0.75, 0.7 }, SKIN, { 0, 2.12, 0 })
	return model
end

local function thigh(): Model
	local model: Model = {}
	box(model, HIP, { 0.92, 1.1, 0.92 }, TROUSERS, { 0, 1.5, 0 })
	return model
end

-- From the knee down.
local function shin(): Model
	local model: Model = {}
	-- Reaches into the thigh, so a bent knee has no gap.
	box(model, KNEE, { 0.9, 0.6, 0.9 }, TROUSERS, { 0, 1.05, 0 })
	box(model, KNEE, { 0.96, 0.7, 0.98 }, BOOTS, { 0, 0.45, 0 })
	box(model, KNEE, { 0.98, 0.22, 1.35 }, DARK_BOOTS, { 0, 0.12, 0.18 })
	box(model, KNEE, { 1, 0.16, 1.06 }, DARK_BOOTS, { 0, 0.78, 0 })
	return model
end

local function torso(): Model
	local model: Model = {}
	box(model, HIPS, { 1.8, 2, 0.96 }, SHIRT, { 0, 3, 0 })
	-- A belt, an apron and a bag.
	box(model, HIPS, { 2.04, 0.3, 1.04 }, colors.DARK_POLE, { 0, 2.15, 0 })
	box(model, HIPS, { 0.4, 0.36, 0.1 }, colors.YELLOW, { 0, 2.15, 0.55 })
	box(model, HIPS, { 1.05, 0.7, 0.12 }, colors.RUST, { 0, 1.85, 0.62 }, 0, -8)
	box(model, HIPS, { 1.05, 0.14, 0.14 }, colors.CREAM, { 0, 1.52, 0.68 }, 0, -8)
	box(model, HIPS, { 0.6, 0.7, 0.45 }, colors.WOOD, { 1.1, 1.85, 0.35 }, 20)
	box(model, HIPS, { 0.64, 0.2, 0.5 }, colors.DARK_POLE, { 1.1, 2.15, 0.37 }, 20)
	-- A scarf.
	box(model, HIPS, { 1.5, 0.34, 1.3 }, colors.RED, { 0, 4, 0 })
	box(model, HIPS, { 0.4, 0.9, 0.14 }, colors.DARK_RED, { 0.25, 3.5, 0.6 }, 0, 0, 6)
	-- A kapote, worn open.
	for _, side in SIDES do
		local roll = side * 4
		box(model, HIPS, { 0.5, 2.5, 0.2 }, colors.YELLOW, { side * 0.84, 2.85, 0.6 }, 0, 0, roll)
		local at = { side * 1.02, 2.82, 0 }
		box(model, HIPS, { 0.18, 2.5, 1.24 }, colors.DARK_YELLOW, at, 0, 0, roll)
	end
	box(model, HIPS, { 2.2, 2.6, 0.2 }, colors.YELLOW, { 0, 2.8, -0.62 }, 0, 3)
	box(model, HIPS, { 1.5, 0.6, 0.5 }, colors.DARK_YELLOW, { 0, 4, -0.75 }, 0, -20)
	-- A braid over one shoulder.
	for index = 0, 3 do
		local wide = 0.44 - 0.04 * index
		local at = { 0.72 + 0.05 * index, 4.15 - index * 0.4, if index < 2 then 0.65 else 0.75 }
		box(model, HIPS, { wide, 0.42, wide - 0.02 }, HAIR, at, index % 2 * 30, 0, 8)
	end
	box(model, HIPS, { 0.4, 0.14, 0.4 }, colors.TEAL, { 0.9, 2.72, 0.75 })
	return model
end

local function head(): Model
	local model: Model = {}
	can(model, NECK, 1.24, 1.2, SKIN, { 0, 4.12, 0 })
	box(model, NECK, { 0.8, 0.16, 0.7 }, SKIN, { 0, 4.12, 0.12 })
	box(model, NECK, { 1.36, 1.15, 0.8 }, HAIR, { 0, 4.72, -0.34 })
	for _, side in SIDES do
		box(model, NECK, { 0.2, 0.95, 0.5 }, HAIR, { side * 0.62, 4.72, 0.12 })
		box(model, NECK, { 0.6, 0.2, 0.2 }, HAIR, { side * 0.32, 5.18, 0.55 }, 0, 0, side * -14)
	end
	return model
end

local function hat(): Model
	local model: Model = {}
	for index, ring in HAT do
		local color = if index % 2 == 1 then colors.STRAW else colors.DARK_STRAW
		can(model, NECK, ring[1], ring[2], color, { 0, ring[3], 0 })
	end
	can(model, NECK, 2.7, 0.08, colors.RUST, { 0, 5.22, 0 })
	return model
end

-- What the merchant holds. The hand is in the middle of each.
local function broom(): Model
	local model: Model = {}
	pole(model, HAND, { 0, -1.6, 0 }, { 0, 1.7, 0 }, 0.16, colors.LIGHT_POLE)
	can(model, HAND, 0.34, 0.3, colors.RED, { 0, -1.8, 0 })
	for index = 0, 4 do
		local x, z = math.cos(math.rad(index * 72)) * 0.26, math.sin(math.rad(index * 72)) * 0.26
		pole(model, HAND, { x / 3, -1.6, z / 3 }, { x, -2.7, z }, 0.16, colors.DARK_STRAW)
	end
	return model
end

local function stick(): Model
	local model: Model = {}
	pole(model, HAND, { 0, 0.6, 0 }, { 0, -2.4, 0 }, 0.18, colors.OLD_WOOD)
	pole(model, HAND, { 0, -2.1, 0 }, { 0, -2.6, 0 }, 0.22, colors.BLACK)
	return model
end

local function bucket(filling: { number }): Model
	local model: Model = {}
	can(model, HAND, 0.85, 0.75, colors.IRON, { 0, -1, 0 })
	can(model, HAND, 0.95, 0.12, colors.OLD_IRON, { 0, -0.32, 0 })
	can(model, HAND, 0.7, 0.1, filling, { 0, -0.28, 0 })
	for _, side in SIDES do
		pole(model, HAND, { side * 0.42, -0.3, 0 }, { 0, 0.05, 0 }, 0.07, colors.OLD_WOOD)
	end
	return model
end

local function sack(): Model
	local model: Model = {}
	box(model, HAND, { 1, 1.1, 0.8 }, colors.DARK_CREAM, { 0, -0.75, 0 })
	box(model, HAND, { 0.35, 0.3, 0.35 }, colors.CREAM, { 0, -0.1, 0 })
	box(model, HAND, { 1.06, 0.12, 0.86 }, colors.ROPE, { 0, -0.6, 0 })
	return model
end

return {
	models = {
		Torso = torso(),
		Head = head(),
		-- Apart from the head, because its shadow would hide the face.
		Hat = hat(),
		-- Used for both arms, and for both legs.
		Arm = arm(),
		Thigh = thigh(),
		Shin = shin(),
		Broom = broom(),
		Stick = stick(),
		Bucket = bucket(colors.GREEN),
		Sack = sack(),
		WaterBucket = bucket(colors.TEAL),
	} :: { [string]: Model },
}
