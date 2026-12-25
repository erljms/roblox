--!strict
-- Building blocks for everything in the sea: branches between two points, and fish.

local PieceTurns = require("./PieceTurns")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model
type Color = { number }
export type Point = { number }
export type FishLook = {
	length: number,
	height: number,
	width: number,
	back: Color,
	belly: Color,
	fin: Color,
	-- Lines across the body, in this color.
	stripes: Color?,
	-- Dots on the sides, in this color.
	spots: Color?,
	-- How long the tail and the top fin are, next to the body. 1 is normal.
	finSize: number?,
}

local SeaPieces = {}

local EYE = { 24, 26, 34 }
local EYE_RING = { 246, 240, 214 }
-- A straight branch. A round one looks smoother, and needs about eight times as many triangles.
function SeaPieces.branch(
	model: Model,
	from: Point,
	to: Point,
	width: number,
	color: Color,
	isRound: boolean?
)
	local x, y, z = to[1] - from[1], to[2] - from[2], to[3] - from[3]
	local flat = math.sqrt(x * x + z * z)
	local length = math.sqrt(flat * flat + y * y)
	local yaw = if flat < 0.001 then 0 else math.deg(math.atan2(-x, -z))
	local turn =
		PieceTurns.times(PieceTurns.turnY(yaw), PieceTurns.turnX(math.deg(math.atan2(y, flat))))
	if isRound then
		turn = PieceTurns.times(turn, PieceTurns.turnY(90))
	end
	table.insert(
		model,
		PieceTurns.piece(
			if isRound then "Cylinder" else "Block",
			if isRound then { length, width, width } else { width, width, length },
			color,
			{ (from[1] + to[1]) / 2, (from[2] + to[2]) / 2, (from[3] + to[3]) / 2 },
			turn
		)
	)
end

-- The point `length` away from another one. `lean` is measured from straight up, in degrees like `yaw`.
function SeaPieces.away(from: Point, yaw: number, lean: number, length: number): Point
	local flat = math.sin(math.rad(lean)) * length
	return {
		from[1] - math.sin(math.rad(yaw)) * flat,
		from[2] + math.cos(math.rad(lean)) * length,
		from[3] - math.cos(math.rad(yaw)) * flat,
	}
end

-- A flat dot on both sides of a fish.
local function dots(
	model: Model,
	look: FishLook,
	across: number,
	color: Color,
	y: number,
	z: number
)
	-- Where the oval body is this high and this far back.
	local share = 1 - (2 * z / look.length) ^ 2 - (2 * y / look.height) ^ 2
	table.insert(
		model,
		PieceTurns.piece(
			"Cylinder",
			{ look.width * math.sqrt(math.max(share, 0)) + 0.1, across, across },
			color,
			{ 0, y, z },
			PieceTurns.turnY(0)
		)
	)
end

-- A thin blade that stands up and leans by `slant` degrees.
local function fin(
	model: Model,
	high: number,
	long: number,
	color: Color,
	place: Point,
	slant: number
)
	table.insert(
		model,
		PieceTurns.piece("Block", { 0.1, high, long }, color, place, PieceTurns.turnX(slant))
	)
end

-- A fork of two blades.
function SeaPieces.tail(model: Model, z: number, long: number, color: Color)
	for _, side in { 1, -1 } do
		fin(
			model,
			long * 0.36,
			long,
			color,
			{ side * 0.012, side * long * 0.27, z + long * 0.36 },
			-side * 34
		)
	end
end

-- A smooth body with a lighter belly.
function SeaPieces.body(
	model: Model,
	width: number,
	height: number,
	length: number,
	back: Color,
	belly: Color
)
	table.insert(model, PlantShapes.piece("Oval", { width, height, length }, back, 0))
	-- Wider than the back, so it shows, and lower, so the back stays on top.
	table.insert(
		model,
		PlantShapes.piece(
			"Oval",
			{ width * 1.06, height * 0.74, length * 0.92 },
			belly,
			-height * 0.17
		)
	)
end

-- A fish that looks toward -Z, like everything in Roblox does, with its middle at 0, 0, 0.
function SeaPieces.fish(look: FishLook): Model
	local model: Model = {}
	local length, height, width = look.length, look.height, look.width
	local finSize = look.finSize or 1
	SeaPieces.body(model, width, height, length, look.back, look.belly)

	local stripes, spots = look.stripes, look.spots
	if stripes then
		for _, share in { -0.2, 0.04, 0.27 } do
			local narrower = math.sqrt(1 - (2 * share) ^ 2)
			table.insert(
				model,
				PieceTurns.piece(
					"Block",
					{ width * narrower * 0.98 + 0.06, height * narrower * 0.7, length * 0.055 },
					stripes,
					{ 0, height * 0.04, share * length },
					PieceTurns.turnX(8)
				)
			)
		end
	end
	if spots then
		for index = 1, 6 do
			local z = (index % 3 - 0.8) * 0.17 + index * 0.012
			dots(model, look, height * 0.13, spots, height * (0.27 - index * 0.065), z * length)
		end
	end

	SeaPieces.tail(model, length * 0.42, length * 0.32 * finSize, look.fin)
	local top = height * 0.4 * finSize
	fin(model, top, length * 0.4, look.fin, { 0, height * 0.47, length * 0.04 }, 5)
	fin(model, top * 0.8, length * 0.16, look.fin, { 0, -height * 0.42, length * 0.16 }, 28)
	for _, side in { 1, -1 } do
		table.insert(
			model,
			PieceTurns.piece(
				"Block",
				{ 0.08, height * 0.24, length * 0.18 },
				look.fin,
				{ side * (width * 0.52 + 0.05), -height * 0.14, -length * 0.06 },
				PieceTurns.times(PieceTurns.turnY(side * 24), PieceTurns.turnX(-22))
			)
		)
	end

	local eye = math.max(height * 0.19, 0.15)
	dots(model, look, eye, EYE_RING, height * 0.1, -length * 0.33)
	dots(model, {
		length = length,
		height = height,
		width = width + 0.06,
		back = EYE,
		belly = EYE,
		fin = EYE,
	}, eye * 0.6, EYE, height * 0.1, -length * 0.33)
	return model
end

return SeaPieces
