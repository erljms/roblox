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
-- { how far from the nose, height, width }, as shares of the whole fish.
local BODY = {
	{ 0.17, 0.62, 0.72 },
	{ 0.34, 0.94, 1 },
	{ 0.52, 1, 0.94 },
	{ 0.7, 0.72, 0.7 },
	{ 0.85, 0.4, 0.44 },
}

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

-- A round, flat disc that faces sideways.
local function disc(model: Model, across: number, width: number, color: Color, z: number, y: number)
	table.insert(
		model,
		PieceTurns.piece(
			"Cylinder",
			{ width, across, across },
			color,
			{ 0, y, z },
			PieceTurns.turnY(0)
		)
	)
end

-- A thin square on its corner, or a slanted blade. `slant` is in degrees.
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

-- A fish that looks toward -Z, like everything in Roblox does, with its middle at 0, 0, 0.
function SeaPieces.fish(look: FishLook): Model
	local model: Model = {}
	local length, height, width = look.length, look.height, look.width
	local finSize = look.finSize or 1
	local nose = -length / 2
	for index, part in BODY do
		local z = nose + part[1] * length
		-- Discs next to each other overlap, so together they make a smooth outline.
		local across = math.max(height * part[2], length * 0.2)
		disc(model, across, width * part[3], look.back, z, 0)
		if index < #BODY then
			-- A bit wider than the back, or both would flicker.
			disc(model, across * 0.72, width * part[3] + 0.06, look.belly, z, -across * 0.17)
		end
	end

	local stripes, spots = look.stripes, look.spots
	if stripes then
		for index = 1, 3 do
			local part = BODY[index + 1]
			local z = nose + (part[1] - 0.02) * length
			table.insert(
				model,
				PieceTurns.piece(
					"Block",
					{ width * part[3] + 0.12, height * part[2] * 0.86, length * 0.05 },
					stripes,
					{ 0, 0, z },
					PieceTurns.turnX(8)
				)
			)
		end
	end
	if spots then
		for index = 1, 6 do
			local part = BODY[index % 3 + 2]
			local z = nose + (part[1] + (index % 2 - 0.5) * 0.1) * length
			disc(
				model,
				height * 0.13,
				width * part[3] + 0.14,
				spots,
				z,
				height * (0.24 - (index - 1) * 0.07)
			)
		end
	end

	-- The tail is two blades that spread out, so it looks like a fork.
	local tail = length * 0.3 * finSize
	for _, side in { 1, -1 } do
		fin(
			model,
			tail * 0.42,
			tail,
			look.fin,
			{ side * 0.012, side * tail * 0.3, length * 0.4 + tail * 0.4 },
			-side * 38
		)
	end
	local top = height * 0.42 * finSize
	fin(model, top, length * 0.36, look.fin, { 0, height * 0.46, length * 0.02 }, -9)
	fin(model, top * 0.8, length * 0.16, look.fin, { 0, -height * 0.44, length * 0.14 }, 28)
	for _, side in { 1, -1 } do
		table.insert(
			model,
			PieceTurns.piece(
				"Block",
				{ 0.08, height * 0.26, length * 0.2 },
				look.fin,
				{ side * (width * 0.5 + 0.06), -height * 0.12, -length * 0.06 },
				PieceTurns.times(PieceTurns.turnY(side * 24), PieceTurns.turnX(-22))
			)
		)
	end

	local eye = math.max(height * 0.2, 0.14)
	local eyeZ = nose + 0.19 * length
	disc(model, eye, width * 0.72 + 0.12, EYE_RING, eyeZ, height * 0.12)
	disc(model, eye * 0.6, width * 0.72 + 0.18, EYE, eyeZ, height * 0.12)
	return model
end

return SeaPieces
