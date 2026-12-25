--!strict
-- The merchant's small pig, and the little stall it carries. Its back is as high as a player's hip.

local CampParts = require("./CampParts")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model
type Point = CampParts.Point

local colors, FRAME = CampParts.colors, CampParts.places.pig

local PINK, DARK_PINK = { 226, 158, 150 }, { 204, 130, 124 }
local SNOUT = { 238, 178, 168 }
local SPOT = { 92, 70, 72 }
local HOOF = { 70, 54, 50 }
local SIDES = { -1, 1 }
-- Makes the whole pig and its stall larger or smaller.
local SCALE = 0.85
-- Roblox parts can't be thinner than this.
local THINNEST = 0.05

local function scaled(at: Point): Point
	return { at[1] * SCALE, at[2] * SCALE, at[3] * SCALE }
end

local function box(
	model: Model,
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
	CampParts.box(model, FRAME, real, color, scaled(at), yaw, lean, roll)
end

local function pole(model: Model, from: Point, to: Point, width: number, color: { number })
	local real = math.max(width * SCALE, THINNEST)
	CampParts.pole(model, FRAME, scaled(from), scaled(to), real, color)
end

local function can(model: Model, width: number, height: number, color: { number }, at: Point)
	pole(model, at, { at[1], at[2] + height, at[3] }, width, color)
end

local function pig(): Model
	local model: Model = {}
	pole(model, { 0, 1.65, -1.6 }, { 0, 1.65, 1.5 }, 1.9, PINK)
	pole(model, { 0, 1.62, -1.9 }, { 0, 1.62, -1.5 }, 1.5, DARK_PINK)
	pole(model, { 0, 1.7, 1.4 }, { 0, 1.78, 1.8 }, 1.6, DARK_PINK)
	for _, side in SIDES do
		for _, front in SIDES do
			can(model, 0.6, 0.95, PINK, { side * 0.55, 0.25, front * 1.1 })
			can(model, 0.64, 0.28, HOOF, { side * 0.55, 0, front * 1.1 })
		end
	end
	-- The head.
	pole(model, { 0, 1.95, 1.6 }, { 0, 1.9, 2.7 }, 1.45, PINK)
	pole(model, { 0, 1.75, 2.6 }, { 0, 1.72, 3.1 }, 0.8, SNOUT)
	box(model, { 0.5, 0.07, 0.08 }, DARK_PINK, { 0, 1.34, 2.72 })
	for _, side in SIDES do
		local yaw, roll = side * 25, side * -35
		box(model, { 0.14, 0.22, 0.06 }, HOOF, { side * 0.17, 1.74, 3.11 })
		box(model, { 0.16, 0.2, 0.1 }, colors.HAIR, { side * 0.42, 2.2, 2.68 })
		box(model, { 0.62, 0.12, 0.6 }, DARK_PINK, { side * 0.62, 2.62, 2.15 }, yaw, 38, roll)
		box(model, { 0.4, 0.1, 0.36 }, SPOT, { side * 0.68, 2.66, 2.2 }, yaw, 38, roll)
	end
	-- A curly tail.
	pole(model, { 0, 2, -1.9 }, { 0.15, 2.3, -2.2 }, 0.16, DARK_PINK)
	pole(model, { 0.15, 2.3, -2.2 }, { -0.1, 2.45, -2.35 }, 0.14, DARK_PINK)
	pole(model, { -0.1, 2.45, -2.35 }, { 0.1, 2.2, -2.45 }, 0.12, DARK_PINK)
	-- Straps and a red collar with a bell.
	for _, front in SIDES do
		box(model, { 2.02, 0.1, 0.26 }, colors.DARK_POLE, { 0, 0.72, front * 0.95 })
		for _, side in SIDES do
			box(model, { 0.1, 1.7, 0.26 }, colors.DARK_POLE, { side, 1.55, front * 0.95 })
		end
	end
	pole(model, { 0, 1.7, 1.52 }, { 0, 1.74, 1.7 }, 1.98, colors.RED)
	box(model, { 0.3, 0.36, 0.3 }, colors.YELLOW, { 0, 0.72, 1.72 })
	return model
end

local function goods(model: Model)
	-- A medkit.
	box(model, { 1, 0.65, 0.75 }, colors.GREEN, { -0.55, 3.22, 0.5 })
	box(model, { 0.42, 0.12, 0.05 }, colors.WHITE, { -0.55, 3.24, 0.89 })
	box(model, { 0.12, 0.42, 0.05 }, colors.WHITE, { -0.55, 3.24, 0.89 })
	-- Folded kapotes.
	box(model, { 0.9, 0.4, 0.8 }, colors.YELLOW, { 0.55, 3.1, 0.5 })
	box(model, { 0.8, 0.3, 0.7 }, colors.DARK_YELLOW, { 0.55, 3.42, 0.5 })
	-- A basket and two jars.
	can(model, 0.85, 0.6, colors.STRAW, { -0.5, 2.9, -0.65 })
	can(model, 0.95, 0.14, colors.DARK_STRAW, { -0.5, 3.45, -0.65 })
	can(model, 0.36, 0.7, colors.GLASS, { 0.35, 2.9, -0.6 })
	can(model, 0.36, 0.6, colors.BLUE, { 0.8, 2.9, -0.75 })
	-- A salbabida.
	for index = 0, 7 do
		local degrees = index * 45 + 22.5
		local up, forward = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
		local color = if index % 2 == 1 then colors.WHITE else colors.ORANGE
		local wide = if index % 2 == 1 then 0.3 else 0.27
		local at = { 1.42, 3.75 + up * 0.52, forward * 0.52 - 0.1 }
		box(model, { wide, 0.5, wide }, color, at, 0, degrees + 90)
	end
	-- A pot and a lantern.
	pole(model, { -1.3, 3.75, 0.4 }, { -1.42, 3.35, 0.4 }, 0.05, colors.IRON)
	can(model, 0.6, 0.4, colors.IRON, { -1.42, 2.95, 0.4 })
	pole(model, { 1.15, 4.6, 1 }, { 1.15, 4.35, 1.35 }, 0.06, colors.IRON)
	box(model, { 0.42, 0.1, 0.42 }, colors.IRON, { 1.15, 4.32, 1.4 })
	box(model, { 0.32, 0.46, 0.32 }, colors.GLASS, { 1.15, 4.05, 1.4 })
	box(model, { 0.42, 0.1, 0.42 }, colors.IRON, { 1.15, 3.78, 1.4 })
end

local function stall(): Model
	local model: Model = {}
	-- A blanket under a wooden floor.
	box(model, { 1.7, 0.16, 2.7 }, colors.TEAL, { 0, 2.62, -0.1 })
	box(model, { 2.7, 0.18, 2.5 }, colors.PALE_WOOD, { 0, 2.8, -0.1 })
	for _, side in SIDES do
		local roll = side * 8
		box(model, { 0.1, 0.9, 2.7 }, colors.TEAL, { side, 2.22, -0.1 }, 0, 0, roll)
		box(model, { 0.12, 0.16, 2.72 }, colors.CREAM, { side * 1.07, 1.82, -0.1 }, 0, 0, roll)
		-- A wooden box on each side.
		box(model, { 0.75, 0.85, 2.1 }, colors.WOOD, { side * 1.5, 2.3, -0.1 })
		for _, y in { 2, 2.62 } do
			box(model, { 0.82, 0.14, 2.2 }, colors.PALE_WOOD, { side * 1.5, y, -0.1 })
		end
		box(model, { 0.3, 0.3, 0.3 }, colors.ROPE, { side * 1.5, 2.86, 0.95 })
		pole(model, { side * 1.15, 2.8, 0.95 }, { side * 1.15, 4.75, 0.95 }, 0.2, colors.POLE)
		pole(model, { side * 1.15, 2.8, -1.15 }, { side * 1.15, 5.15, -1.15 }, 0.2, colors.POLE)
		pole(
			model,
			{ side * 1.15, 3.75, -1.15 },
			{ side * 1.15, 3.75, 0.95 },
			0.12,
			colors.LIGHT_POLE
		)
		box(model, { 0.12, 0.62, 0.62 }, colors.ROPE, { side * 0.7, 5.35, -1 })
	end
	-- The roof, a rolled mat on top, and the striped edge.
	local rows = {}
	for _, point in CampParts.hanging({ -1.55, 5.3 }, { 1.55, 4.75 }, 3, 0.12) do
		table.insert(rows, {
			scaled({ -1.5, point[2], point[1] }),
			scaled({ 1.5, point[2], point[1] }),
		})
	end
	CampParts.cloth(model, FRAME, rows, { colors.LIGHT_RUST, colors.RUST })
	pole(model, { -1.3, 5.35, -1 }, { 1.3, 5.35, -1 }, 0.55, colors.TEAL)
	for index = 0, 4 do
		local isLight = index % 2 == 1
		local at = { index * 0.6 - 1.2, if isLight then 4.57 else 4.51, 1.56 }
		local high = if isLight then 0.36 else 0.48
		box(model, { 0.58, high, 0.08 }, if isLight then colors.CREAM else colors.DARK_RUST, at)
	end
	goods(model)
	return model
end

return {
	pig = pig,
	stall = stall,
	solids = { CampParts.solid(FRAME, { 3, 4.2, 4.6 }, 0, 0.3) } :: { CampParts.Solid },
}
