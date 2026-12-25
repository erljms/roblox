--!strict
-- Puts a piece of a model at any place and turn. Pieces are described around the middle of their model, so
-- this works out the angles that give the same result there.

local PlantShapes = require("./PlantShapes")

-- Three rows of three numbers.
export type Turn = { { number } }

local PieceTurns = {}

local UPRIGHT = 1 - 1e-9

function PieceTurns.times(a: Turn, b: Turn): Turn
	local result: Turn = { {}, {}, {} }
	for row = 1, 3 do
		for column = 1, 3 do
			result[row][column] = a[row][1] * b[1][column]
				+ a[row][2] * b[2][column]
				+ a[row][3] * b[3][column]
		end
	end
	return result
end

function PieceTurns.turnX(degrees: number): Turn
	local c, s = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
	return { { 1, 0, 0 }, { 0, c, -s }, { 0, s, c } }
end

function PieceTurns.turnY(degrees: number): Turn
	local c, s = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
	return { { c, 0, s }, { 0, 1, 0 }, { -s, 0, c } }
end

function PieceTurns.turnZ(degrees: number): Turn
	local c, s = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
	return { { c, -s, 0 }, { s, c, 0 }, { 0, 0, 1 } }
end

function PieceTurns.piece(
	shape: "Block" | "Ball" | "Cylinder" | "Wedge",
	size: { number },
	color: { number },
	place: { number },
	turn: Turn
): PlantShapes.Piece
	local yaw = math.deg(math.atan2(-place[1], -place[3]))
	local left = PieceTurns.times(PieceTurns.turnY(-yaw), turn)
	local roll = math.deg(math.asin(math.clamp(-left[1][2], -1, 1)))
	local tilt = math.deg(math.atan2(left[3][2], left[2][2]))
	local spin = math.deg(math.atan2(left[1][3], left[1][1]))
	if math.abs(left[1][2]) > UPRIGHT then
		-- Rolled a quarter turn, tilt and spin turn the piece the same way, so tilt does all of it.
		roll = if left[1][2] < 0 then 90 else -90
		local side = if left[1][2] < 0 then 1 else -1
		tilt, spin = math.deg(math.atan2(side * left[3][1], side * left[2][1])), 0
	end
	local made = PlantShapes.piece(
		shape,
		size,
		color,
		place[2],
		math.sqrt(place[1] ^ 2 + place[3] ^ 2),
		yaw,
		tilt,
		roll
	)
	made.spin = spin
	return made
end

return PieceTurns
