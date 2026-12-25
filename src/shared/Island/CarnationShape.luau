--!strict
-- How the carnation looks: one open flower, a smaller one and a bud, with ruffled pink and red petals.

local NumberStream = require("./NumberStream")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model
type Color = { number }
-- Three rows of three numbers.
type Turn = { { number } }
-- Where a flower sits: its middle, the direction it leans to and how far, in degrees.
type Seat = { x: number, y: number, z: number, yaw: number, lean: number, size: number }

local STEM = { 98, 140, 100 }
local STEM_LIGHT = { 132, 168, 124 }
local CUP = { 120, 158, 84 }
local WINE = { 158, 24, 48 }
local RED = { 212, 48, 72 }
local ROSE = { 236, 96, 122 }
local PINK = { 248, 156, 174 }
local BLUSH = { 255, 218, 222 }

-- Petals from the outside in: { amount, how far out, height, length, width, how steep, color, edge }
local OPEN: { { any } } = {
	{ 9, 0.44, 0.02, 0.6, 0.46, 2, PINK, BLUSH },
	{ 9, 0.36, 0.14, 0.54, 0.42, 24, ROSE, BLUSH },
	{ 7, 0.25, 0.25, 0.46, 0.36, 46, PINK, BLUSH },
	{ 6, 0.14, 0.33, 0.4, 0.3, 64, RED, PINK },
	{ 3, 0.06, 0.37, 0.36, 0.24, 80, WINE, ROSE },
}
local HALF_OPEN: { { any } } = {
	{ 8, 0.26, 0.08, 0.56, 0.42, 34, ROSE, BLUSH },
	{ 6, 0.17, 0.2, 0.5, 0.36, 56, RED, PINK },
	{ 4, 0.08, 0.28, 0.42, 0.28, 74, WINE, ROSE },
}

local function times(a: Turn, b: Turn): Turn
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

local function turnX(degrees: number): Turn
	local c, s = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
	return { { 1, 0, 0 }, { 0, c, -s }, { 0, s, c } }
end

local function turnY(degrees: number): Turn
	local c, s = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
	return { { c, 0, s }, { 0, 1, 0 }, { -s, 0, c } }
end

local function turnZ(degrees: number): Turn
	local c, s = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
	return { { c, -s, 0 }, { s, c, 0 }, { 0, 0, 1 } }
end

-- Adds a block at any place and turn inside a flower. Pieces are described around the middle of the plant,
-- so this works out the angles that give the same result there.
local function put(
	model: Model,
	seat: Seat,
	size: { number },
	color: Color,
	at: { number },
	turn: Turn
)
	local lean = times(turnY(seat.yaw), turnX(-seat.lean))
	local place = { seat.x, seat.y, seat.z }
	for row = 1, 3 do
		place[row] += seat.size * (lean[row][1] * at[1] + lean[row][2] * at[2] + lean[row][3] * at[3])
	end
	local yaw = math.deg(math.atan2(-place[1], -place[3]))
	local left = times(turnY(-yaw), times(lean, turn))
	local block = PlantShapes.piece(
		"Block",
		{ size[1] * seat.size, size[2] * seat.size, size[3] * seat.size },
		color,
		place[2],
		math.sqrt(place[1] ^ 2 + place[3] ^ 2),
		yaw,
		math.deg(math.atan2(left[3][2], left[2][2])),
		math.deg(math.asin(math.clamp(-left[1][2], -1, 1)))
	)
	block.spin = math.deg(math.atan2(left[1][3], left[1][1]))
	table.insert(model, block)
end

local function bloom(model: Model, seed: number, seat: Seat, rings: { { any } })
	local random = NumberStream.new(seed)
	for ringIndex, ring in rings do
		local amount: number, out: number, y: number = ring[1], ring[2], ring[3]
		local length: number, width: number, steep: number = ring[4], ring[5], ring[6]
		for index = 1, amount do
			local yaw = index / amount * 360 + ringIndex * 23 + random() * 10
			-- Petals take turns standing higher and lower and twist a little, which makes the ruffles.
			local rise = steep + (index % 2 * 2 - 1) * 8 + (random() - 0.5) * 8
			local turn = times(
				times(turnY(yaw), turnX(rise)),
				turnZ((index % 2 * 2 - 1) * 14 + (random() - 0.5) * 16)
			)
			local function along(side: number, forward: number): { number }
				local base = turnY(yaw)
				return {
					base[1][3] * -out + turn[1][1] * side - turn[1][3] * forward,
					y + turn[2][1] * side - turn[2][3] * forward,
					base[3][3] * -out + turn[3][1] * side - turn[3][3] * forward,
				}
			end
			put(model, seat, { width, 0.045, length }, ring[7], along(0, 0), turn)
			-- Squares on their corners along the end make the saw-toothed edge.
			local tooth = width / 2 / math.sqrt(2)
			for side = -1, 1, 2 do
				put(
					model,
					seat,
					{ tooth, 0.05, tooth },
					ring[8],
					along(side * width / 4, length / 2),
					times(turn, turnY(45))
				)
			end
		end
	end
	-- The green cup under the petals.
	for index = 0, 1 do
		put(
			model,
			seat,
			{ 0.26, 0.5, 0.26 },
			if index == 0 then CUP else STEM,
			{ 0, -0.24, 0 },
			turnY(index * 45)
		)
	end
end

-- A stem in two straight parts, from the ground to a flower.
local function stem(model: Model, bendOut: number, bendY: number, seat: Seat)
	local flat = math.sqrt(seat.x ^ 2 + seat.z ^ 2)
	local yaw = if flat < 0.01 then 0 else math.deg(math.atan2(-seat.x, -seat.z))
	local fromOut, fromY = 0, 0
	for _, to in { { bendOut, bendY }, { flat, seat.y - 0.3 * seat.size } } do
		local out, up = to[1] - fromOut, to[2] - fromY
		table.insert(
			model,
			PlantShapes.piece(
				"Block",
				{ 0.11, 0.11, math.sqrt(out * out + up * up) + 0.05 },
				STEM,
				fromY + up / 2,
				fromOut + out / 2,
				yaw,
				math.deg(math.atan2(up, out))
			)
		)
		fromOut, fromY = to[1], to[2]
	end
end

local function makeModel(): Model
	local model: Model = {}
	local main: Seat = { x = 0, y = 2.9, z = -0.15, yaw = 0, lean = 14, size = 1.15 }
	local second: Seat = { x = 0.85, y = 2.1, z = 0.35, yaw = 248, lean = 26, size = 0.85 }
	local bud: Seat = { x = -0.7, y = 1.95, z = 0.4, yaw = 120, lean = 16, size = 0.6 }

	stem(model, 0.05, 1.6, main)
	stem(model, 0.35, 1.1, second)
	stem(model, 0.3, 1.1, bud)
	bloom(model, 91, main, OPEN)
	bloom(model, 92, second, HALF_OPEN)

	-- The bud is still closed, with only the tips of its petals showing.
	for index = 0, 1 do
		put(model, bud, { 0.4, 0.8, 0.4 }, CUP, { 0, 0, 0 }, turnY(index * 45))
		put(model, bud, { 0.28, 0.5, 0.28 }, ROSE, { 0, 0.42, 0 }, turnY(index * 45 + 20))
	end

	for index = 1, 6 do
		local color = if index % 2 == 0 then STEM else STEM_LIGHT
		PlantShapes.leaf(model, index * 60 + 20, 1.7, 0.15, 62, 50, STEM, color)
	end
	return model
end

return makeModel()
