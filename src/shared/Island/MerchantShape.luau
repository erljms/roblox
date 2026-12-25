--!strict
-- The merchant at the shop camp, without a face: see MerchantFaces. As tall as a player, and faces the front.

local CampParts = require("./CampParts")
local PlantShapes = require("./PlantShapes")
local WreckParts = require("./WreckParts")

type Model = PlantShapes.Model
type Point = CampParts.Point

local colors, FRAME = CampParts.colors, CampParts.places.merchant
local box, can, beam = CampParts.box, CampParts.can, WreckParts.beam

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

local function between(from: Point, to: Point, share: number): Point
	return {
		from[1] + (to[1] - from[1]) * share,
		from[2] + (to[2] - from[2]) * share,
		from[3] + (to[3] - from[3]) * share,
	}
end

local function arm(model: Model, side: number, elbow: Point, hand: Point)
	beam(model, FRAME, { side * 1.36, 3.7, 0 }, elbow, 0.88, 0.92, colors.YELLOW)
	beam(model, FRAME, elbow, hand, 0.7, 0.7, SKIN)
	-- The edge of the sleeve.
	local from, to = between(elbow, hand, -0.12), between(elbow, hand, 0.12)
	beam(model, FRAME, from, to, 0.96, 0.98, colors.DARK_YELLOW)
end

local function clothes(model: Model)
	for _, side in SIDES do
		local x = side * 0.5
		box(model, FRAME, { 0.92, 1.2, 0.92 }, TROUSERS, { x, 1.45, 0 })
		box(model, FRAME, { 0.96, 0.7, 0.98 }, BOOTS, { x, 0.45, 0 })
		box(model, FRAME, { 0.98, 0.22, 1.35 }, DARK_BOOTS, { x, 0.12, 0.18 })
		box(model, FRAME, { 1, 0.16, 1.06 }, DARK_BOOTS, { x, 0.78, 0 })
	end
	box(model, FRAME, { 1.8, 2, 0.96 }, SHIRT, { 0, 3, 0 })
	-- A belt, an apron and a bag.
	box(model, FRAME, { 2.04, 0.3, 1.04 }, colors.DARK_POLE, { 0, 2.15, 0 })
	box(model, FRAME, { 0.4, 0.36, 0.1 }, colors.YELLOW, { 0, 2.15, 0.55 })
	box(model, FRAME, { 1.05, 0.95, 0.12 }, colors.RUST, { 0, 1.7, 0.56 }, 0, -4)
	box(model, FRAME, { 1.05, 0.14, 0.14 }, colors.CREAM, { 0, 1.28, 0.6 }, 0, -4)
	box(model, FRAME, { 0.6, 0.7, 0.45 }, colors.WOOD, { 1.1, 1.85, 0.35 }, 20)
	box(model, FRAME, { 0.64, 0.2, 0.5 }, colors.DARK_POLE, { 1.1, 2.15, 0.37 }, 20)
	-- A scarf.
	box(model, FRAME, { 1.5, 0.34, 1.3 }, colors.RED, { 0, 4, 0 })
	box(model, FRAME, { 0.4, 0.9, 0.14 }, colors.DARK_RED, { 0.25, 3.5, 0.6 }, 0, 0, 6)
	-- A kapote, worn open.
	for _, side in SIDES do
		local roll = side * 4
		box(model, FRAME, { 0.5, 2.5, 0.2 }, colors.YELLOW, { side * 0.84, 2.85, 0.6 }, 0, 0, roll)
		local at = { side * 1.02, 2.82, 0 }
		box(model, FRAME, { 0.18, 2.5, 1.24 }, colors.DARK_YELLOW, at, 0, 0, roll)
	end
	box(model, FRAME, { 2.2, 2.6, 0.2 }, colors.YELLOW, { 0, 2.8, -0.62 }, 0, 3)
	box(model, FRAME, { 1.5, 0.6, 0.5 }, colors.DARK_YELLOW, { 0, 4, -0.75 }, 0, -20)
end

local function head(model: Model)
	can(model, FRAME, 1.24, 1.2, SKIN, { 0, 4.12, 0 })
	box(model, FRAME, { 0.8, 0.16, 0.7 }, SKIN, { 0, 4.12, 0.12 })
	box(model, FRAME, { 1.36, 1.15, 0.8 }, HAIR, { 0, 4.72, -0.34 })
	for _, side in SIDES do
		box(model, FRAME, { 0.2, 0.95, 0.5 }, HAIR, { side * 0.62, 4.72, 0.12 })
		box(model, FRAME, { 0.6, 0.2, 0.2 }, HAIR, { side * 0.32, 5.18, 0.55 }, 0, 0, side * -14)
	end
	-- A braid over one shoulder.
	for index = 0, 3 do
		local wide = 0.44 - 0.04 * index
		local at = { 0.72 + 0.05 * index, 4.15 - index * 0.4, if index < 2 then 0.65 else 0.75 }
		box(model, FRAME, { wide, 0.42, wide - 0.02 }, HAIR, at, index % 2 * 30, 0, 8)
	end
	box(model, FRAME, { 0.4, 0.14, 0.4 }, colors.TEAL, { 0.9, 2.72, 0.75 })
end

local function body(): Model
	local model: Model = {}
	clothes(model)
	-- One hand waves, and the other rests at the belt.
	arm(model, -1, { -2.25, 4.55, 0.1 }, { -2.55, 5.6, 0.2 })
	arm(model, 1, { 1.75, 2.75, -0.1 }, { 1.25, 2.35, 0.75 })
	head(model)
	return model
end

local function hat(): Model
	local model: Model = {}
	for index, ring in HAT do
		local color = if index % 2 == 1 then colors.STRAW else colors.DARK_STRAW
		can(model, FRAME, ring[1], ring[2], color, { 0, ring[3], 0 })
	end
	can(model, FRAME, 2.7, 0.08, colors.RUST, { 0, 5.22, 0 })
	return model
end

return {
	body = body,
	-- Apart from the body, because its shadow would hide the face.
	hat = hat,
	solids = { CampParts.solid(FRAME, { 2.2, 4.4, 1.3 }, 0, 0) } :: { CampParts.Solid },
}
