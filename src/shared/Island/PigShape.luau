--!strict
-- The parts of the merchant's big pig, and the stall it carries. Its back is as high as a player's chest.
-- Each part has its joint in the middle, so PeopleRig can turn it there.

local CampParts = require("./CampParts")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model
type Point = CampParts.Point

local colors, joint = CampParts.colors, CampParts.joint

local PINK, DARK_PINK = { 226, 158, 150 }, { 204, 130, 124 }
local SNOUT = { 238, 178, 168 }
local NOSTRIL = { 168, 96, 94 }
local EAR = { 240, 184, 176 }
local HOOF = { 70, 54, 50 }
local SIDES = { -1, 1 }
-- Makes the whole pig and its stall larger or smaller.
local SCALE = 1.275
-- The joints, before scaling. The leg is the same model four times.
local BODY, NECK, TAIL, HIP = { 0, 0, 0 }, { 0, 1.95, 1.6 }, { 0, 2, -1.9 }, { 0, 1.2, 0 }
-- Roblox parts can't be thinner than this.
local THINNEST = 0.05

local function scaled(at: Point): Point
	return { at[1] * SCALE, at[2] * SCALE, at[3] * SCALE }
end

local function jointAt(at: Point): CampParts.Frame
	local real = scaled(at)
	return joint(real[1], real[2], real[3])
end

local function box(
	model: Model,
	from: Point,
	size: { number },
	color: { number },
	at: Point,
	yaw: number?,
	lean: number?,
	roll: number?
)
	local real = {}
	for index, side in size do
		real[index] = math.max(side * SCALE, THINNEST)
	end
	CampParts.box(model, jointAt(from), real, color, scaled(at), yaw, lean, roll)
end

local function pole(
	model: Model,
	origin: Point,
	from: Point,
	to: Point,
	width: number,
	color: { number }
)
	local real = math.max(width * SCALE, THINNEST)
	CampParts.pole(model, jointAt(origin), scaled(from), scaled(to), real, color)
end

local function can(
	model: Model,
	origin: Point,
	width: number,
	height: number,
	color: { number },
	at: Point
)
	pole(model, origin, at, { at[1], at[2] + height, at[3] }, width, color)
end

local function body(): Model
	local model: Model = {}
	pole(model, BODY, { 0, 1.65, -1.6 }, { 0, 1.65, 1.5 }, 1.9, PINK)
	pole(model, BODY, { 0, 1.62, -1.9 }, { 0, 1.62, -1.5 }, 1.5, DARK_PINK)
	pole(model, BODY, { 0, 1.7, 1.4 }, { 0, 1.78, 1.8 }, 1.6, DARK_PINK)
	-- Straps and a red collar with a bell.
	for _, front in SIDES do
		box(model, BODY, { 2.02, 0.1, 0.26 }, colors.DARK_POLE, { 0, 0.72, front * 0.95 })
		for _, side in SIDES do
			local at = { side, 1.55, front * 0.95 }
			box(model, BODY, { 0.1, 1.7, 0.26 }, colors.DARK_POLE, at)
		end
	end
	pole(model, BODY, { 0, 1.7, 1.52 }, { 0, 1.74, 1.7 }, 1.98, colors.RED)
	box(model, BODY, { 0.3, 0.36, 0.3 }, colors.YELLOW, { 0, 0.72, 1.72 })
	return model
end

-- Without eyes and mouth: see PigFaces.
local function head(): Model
	local model: Model = {}
	pole(model, NECK, { 0, 1.95, 1.6 }, { 0, 1.9, 2.7 }, 1.45, PINK)
	-- Short, so it doesn't hide the mouth from a player who looks down at it.
	pole(model, NECK, { 0, 1.91, 2.6 }, { 0, 1.9, 2.98 }, 0.64, SNOUT)
	for _, side in SIDES do
		box(model, NECK, { 0.11, 0.18, 0.06 }, NOSTRIL, { side * 0.14, 1.9, 2.98 })
		-- Soft ears that tip forward at the ends.
		local yaw, roll = side * 20, side * -22
		box(model, NECK, { 0.56, 0.12, 0.5 }, DARK_PINK, { side * 0.56, 2.64, 2.1 }, yaw, 20, roll)
		box(model, NECK, { 0.36, 0.1, 0.34 }, EAR, { side * 0.57, 2.69, 2.14 }, yaw, 20, roll)
		box(model, NECK, { 0.46, 0.12, 0.34 }, DARK_PINK, { side * 0.66, 2.5, 2.44 }, yaw, 62, roll)
	end
	return model
end

local function leg(): Model
	local model: Model = {}
	can(model, HIP, 0.6, 0.95, PINK, { 0, 0.25, 0 })
	can(model, HIP, 0.64, 0.28, HOOF, { 0, 0, 0 })
	return model
end

-- A curly one.
local function tail(): Model
	local model: Model = {}
	pole(model, TAIL, { 0, 2, -1.9 }, { 0.15, 2.3, -2.2 }, 0.16, DARK_PINK)
	pole(model, TAIL, { 0.15, 2.3, -2.2 }, { -0.1, 2.45, -2.35 }, 0.14, DARK_PINK)
	pole(model, TAIL, { -0.1, 2.45, -2.35 }, { 0.1, 2.2, -2.45 }, 0.12, DARK_PINK)
	return model
end

local function goods(model: Model)
	-- A medkit.
	box(model, BODY, { 1, 0.65, 0.75 }, colors.GREEN, { -0.55, 3.22, 0.5 })
	box(model, BODY, { 0.42, 0.12, 0.05 }, colors.WHITE, { -0.55, 3.24, 0.89 })
	box(model, BODY, { 0.12, 0.42, 0.05 }, colors.WHITE, { -0.55, 3.24, 0.89 })
	-- Folded kapotes.
	box(model, BODY, { 0.9, 0.4, 0.8 }, colors.YELLOW, { 0.55, 3.1, 0.5 })
	box(model, BODY, { 0.8, 0.3, 0.7 }, colors.DARK_YELLOW, { 0.55, 3.42, 0.5 })
	-- A basket and two jars.
	can(model, BODY, 0.85, 0.6, colors.STRAW, { -0.5, 2.9, -0.65 })
	can(model, BODY, 0.95, 0.14, colors.DARK_STRAW, { -0.5, 3.45, -0.65 })
	can(model, BODY, 0.36, 0.7, colors.GLASS, { 0.35, 2.9, -0.6 })
	can(model, BODY, 0.36, 0.6, colors.BLUE, { 0.8, 2.9, -0.75 })
	-- A salbabida.
	for index = 0, 7 do
		local degrees = index * 45 + 22.5
		local up, forward = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
		local color = if index % 2 == 1 then colors.WHITE else colors.ORANGE
		local wide = if index % 2 == 1 then 0.3 else 0.27
		local at = { 1.42, 3.75 + up * 0.52, forward * 0.52 - 0.1 }
		box(model, BODY, { wide, 0.5, wide }, color, at, 0, degrees + 90)
	end
	-- A pot and a lantern.
	pole(model, BODY, { -1.3, 3.75, 0.4 }, { -1.42, 3.35, 0.4 }, 0.05, colors.IRON)
	can(model, BODY, 0.6, 0.4, colors.IRON, { -1.42, 2.95, 0.4 })
	pole(model, BODY, { 1.15, 4.6, 1 }, { 1.15, 4.35, 1.35 }, 0.06, colors.IRON)
	box(model, BODY, { 0.42, 0.1, 0.42 }, colors.IRON, { 1.15, 4.32, 1.4 })
	box(model, BODY, { 0.32, 0.46, 0.32 }, colors.GLASS, { 1.15, 4.05, 1.4 })
	box(model, BODY, { 0.42, 0.1, 0.42 }, colors.IRON, { 1.15, 3.78, 1.4 })
end

local function stall(): Model
	local model: Model = {}
	-- A blanket under a wooden floor.
	box(model, BODY, { 1.7, 0.16, 2.7 }, colors.TEAL, { 0, 2.62, -0.1 })
	box(model, BODY, { 2.7, 0.18, 2.5 }, colors.PALE_WOOD, { 0, 2.8, -0.1 })
	for _, side in SIDES do
		local roll = side * 8
		box(model, BODY, { 0.1, 0.9, 2.7 }, colors.TEAL, { side, 2.22, -0.1 }, 0, 0, roll)
		box(
			model,
			BODY,
			{ 0.12, 0.16, 2.72 },
			colors.CREAM,
			{ side * 1.07, 1.82, -0.1 },
			0,
			0,
			roll
		)
		-- A wooden box on each side.
		box(model, BODY, { 0.75, 0.85, 2.1 }, colors.WOOD, { side * 1.5, 2.3, -0.1 })
		for _, y in { 2, 2.62 } do
			box(model, BODY, { 0.82, 0.14, 2.2 }, colors.PALE_WOOD, { side * 1.5, y, -0.1 })
		end
		box(model, BODY, { 0.3, 0.3, 0.3 }, colors.ROPE, { side * 1.5, 2.86, 0.95 })
		pole(model, BODY, { side * 1.15, 2.8, 0.95 }, { side * 1.15, 4.75, 0.95 }, 0.2, colors.POLE)
		pole(
			model,
			BODY,
			{ side * 1.15, 2.8, -1.15 },
			{ side * 1.15, 5.15, -1.15 },
			0.2,
			colors.POLE
		)
		pole(
			model,
			BODY,
			{ side * 1.15, 3.75, -1.15 },
			{ side * 1.15, 3.75, 0.95 },
			0.12,
			colors.LIGHT_POLE
		)
		box(model, BODY, { 0.12, 0.62, 0.62 }, colors.ROPE, { side * 0.7, 5.35, -1 })
	end
	-- The roof, a rolled mat on top, and the striped edge.
	local rows = {}
	for _, point in CampParts.hanging({ -1.55, 5.3 }, { 1.55, 4.75 }, 3, 0.12) do
		table.insert(rows, {
			scaled({ -1.5, point[2], point[1] }),
			scaled({ 1.5, point[2], point[1] }),
		})
	end
	CampParts.cloth(model, jointAt(BODY), rows, { colors.LIGHT_RUST, colors.RUST })
	pole(model, BODY, { -1.3, 5.35, -1 }, { 1.3, 5.35, -1 }, 0.55, colors.TEAL)
	for index = 0, 4 do
		local isLight = index % 2 == 1
		local at = { index * 0.6 - 1.2, if isLight then 4.57 else 4.51, 1.56 }
		local high = if isLight then 0.36 else 0.48
		box(
			model,
			BODY,
			{ 0.58, high, 0.08 },
			if isLight then colors.CREAM else colors.DARK_RUST,
			at
		)
	end
	goods(model)
	return model
end

-- What the merchant loads on it before a storm: the cloth and poles of the tents, and sacks with goods.
local function packs(): Model
	local model: Model = {}
	pole(model, BODY, { -1.5, 5.6, -0.2 }, { 1.5, 5.6, -0.2 }, 0.7, colors.RED)
	pole(model, BODY, { -1.4, 5.45, 0.6 }, { 1.4, 5.45, 0.6 }, 0.6, colors.RUST)
	for _, side in SIDES do
		-- Ropes around the rolls.
		box(model, BODY, { 0.14, 0.78, 1.7 }, colors.ROPE, { side * 0.8, 5.55, 0.15 })
		pole(
			model,
			BODY,
			{ side * 0.35, 6.02, -1.9 },
			{ side * 0.35, 6.02, 1.7 },
			0.18,
			colors.POLE
		)
		pole(
			model,
			BODY,
			{ side * 0.12, 6.04, -1.8 },
			{ side * 0.12, 6.04, 1.8 },
			0.18,
			colors.LIGHT_POLE
		)
		box(model, BODY, { 0.7, 1.05, 1.1 }, colors.DARK_CREAM, { side * 2.1, 2.25, 0.4 })
		box(model, BODY, { 0.6, 0.85, 0.9 }, colors.STRAW, { side * 2.05, 2.3, -0.75 })
		box(model, BODY, { 0.76, 0.12, 1.16 }, colors.ROPE, { side * 2.1, 2.5, 0.4 })
		box(model, BODY, { 0.3, 0.25, 0.4 }, colors.CREAM, { side * 2.1, 2.88, 0.4 })
	end
	return model
end

return {
	scale = SCALE,
	models = {
		PigBody = body(),
		PigStall = stall(),
		PigPacks = packs(),
		PigHead = head(),
		PigLeg = leg(),
		PigTail = tail(),
	} :: { [string]: Model },
	-- Where the joints are on the finished pig, from the ground under its middle.
	joints = {
		head = scaled(NECK),
		tail = scaled(TAIL),
		-- Of the leg in front on the right. The others mirror it.
		leg = scaled({ 0.55, HIP[2], 1.1 }),
		collar = scaled({ 0, 2.7, 1.6 }),
	},
}
