--!strict
-- The poles, ropes and cloth that the shop camp is made of. Everything is placed in a frame, which moves and
-- turns a whole tent at once. In a frame, z goes to the front and y is the height above the ground.

local PieceTurns = require("./PieceTurns")
local PlantShapes = require("./PlantShapes")
local WreckParts = require("./WreckParts")

type Model = PlantShapes.Model
type Color = { number }
export type Point = WreckParts.Point
export type Frame = WreckParts.Frame
-- An invisible block that players bump into.
export type Solid = { size: { number }, place: Point, turn: PieceTurns.Turn }

local move = WreckParts.move

local CampParts = {}

CampParts.move = move

CampParts.colors = {
	RED = { 150, 46, 42 },
	DARK_RED = { 118, 34, 36 },
	LIGHT_RED = { 170, 60, 50 },
	CREAM = { 222, 206, 172 },
	DARK_CREAM = { 198, 180, 146 },
	RUST = { 182, 104, 56 },
	DARK_RUST = { 152, 82, 46 },
	LIGHT_RUST = { 200, 122, 68 },
	TEAL = { 62, 104, 112 },
	DARK_TEAL = { 44, 76, 86 },
	LIGHT_TEAL = { 78, 122, 128 },
	POLE = { 134, 98, 60 },
	DARK_POLE = { 104, 74, 48 },
	LIGHT_POLE = { 166, 128, 82 },
	ROPE = { 214, 190, 136 },
	WOOD = { 126, 92, 64 },
	OLD_WOOD = { 96, 70, 50 },
	PALE_WOOD = { 164, 132, 96 },
	BLACK = { 34, 30, 32 },
	ASH = { 62, 56, 56 },
	IRON = { 78, 78, 86 },
	OLD_IRON = { 142, 84, 56 },
	YELLOW = { 246, 200, 58 },
	DARK_YELLOW = { 214, 164, 40 },
	ORANGE = { 236, 116, 40 },
	WHITE = { 250, 247, 238 },
	GREEN = { 58, 140, 84 },
	BLUE = { 70, 120, 190 },
	SCREEN = { 150, 214, 236 },
	FISH = { 176, 150, 108 },
	DARK_FISH = { 128, 104, 78 },
	STONE = { 104, 96, 104 },
	MUD = { 96, 74, 54 },
	DARK_MUD = { 82, 62, 46 },
	PUDDLE = { 147, 167, 174 },
	DRIFT = { 142, 120, 94 },
	DARK_DRIFT = { 116, 96, 74 },
	LEAF = { 88, 112, 56 },
	DARK_LEAF = { 70, 92, 50 },
	MOSS = { 130, 156, 58 },
	GLASS = { 240, 220, 150 },
	STRAW = { 222, 190, 116 },
	DARK_STRAW = { 192, 156, 86 },
	HAIR = { 46, 34, 32 },
}
local colors = CampParts.colors

-- `yaw` is in degrees.
function CampParts.frame(x: number, z: number, yaw: number): Frame
	return { place = { x, 0, z }, turn = PieceTurns.turnY(yaw) }
end

-- For something that turns around a joint: the joint becomes the middle of its model.
function CampParts.joint(x: number, y: number, z: number): Frame
	return { place = { -x, -y, -z }, turn = PieceTurns.turnY(0) }
end

CampParts.places = {
	bigTent = CampParts.frame(0, -1, 0),
	smallTent = CampParts.frame(-16, -1.5, 40),
	stall = CampParts.frame(16, -0.5, -34),
	fire = CampParts.frame(-1, 11, 0),
	-- Things that stand by themselves.
	ground = CampParts.frame(0, 0, 0),
}

local function minus(a: Point, b: Point): Point
	return { a[1] - b[1], a[2] - b[2], a[3] - b[3] }
end

local function along(from: Point, direction: Point, distance: number): Point
	return {
		from[1] + direction[1] * distance,
		from[2] + direction[2] * distance,
		from[3] + direction[3] * distance,
	}
end

local function middle(a: Point, b: Point): Point
	return { (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, (a[3] + b[3]) / 2 }
end

local function dot(a: Point, b: Point): number
	return a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
end

local function cross(a: Point, b: Point): Point
	return {
		a[2] * b[3] - a[3] * b[2],
		a[3] * b[1] - a[1] * b[3],
		a[1] * b[2] - a[2] * b[1],
	}
end

-- The direction of `a`, and how long it is.
local function unit(a: Point): (Point, number)
	local length = math.sqrt(dot(a, a))
	return { a[1] / length, a[2] / length, a[3] / length }, length
end

-- A turn whose x, y and z sides point in these directions.
local function facing(x: Point, y: Point, z: Point): PieceTurns.Turn
	return { { x[1], y[1], z[1] }, { x[2], y[2], z[2] }, { x[3], y[3], z[3] } }
end

local function add(
	model: Model,
	frame: Frame,
	shape: "Block" | "Cylinder" | "Wedge",
	size: { number },
	color: Color,
	at: Point,
	turn: PieceTurns.Turn
)
	local place = move(frame, at)
	table.insert(
		model,
		PieceTurns.piece(shape, size, color, place, PieceTurns.times(frame.turn, turn))
	)
end

-- Angles are in degrees: `lean` around x, then `yaw` around the way up. `roll` comes first, around z.
function CampParts.box(
	model: Model,
	frame: Frame,
	size: { number },
	color: Color,
	at: Point,
	yaw: number?,
	lean: number?,
	roll: number?
)
	local turn = PieceTurns.times(
		PieceTurns.turnY(yaw or 0),
		PieceTurns.times(PieceTurns.turnX(lean or 0), PieceTurns.turnZ(roll or 0))
	)
	add(model, frame, "Block", size, color, at, turn)
end

-- A round pole or rope between two points.
function CampParts.pole(
	model: Model,
	frame: Frame,
	from: Point,
	to: Point,
	width: number,
	color: Color
)
	local x, length = unit(minus(to, from))
	local z = unit(cross(x, if math.abs(x[2]) > 0.98 then { 1, 0, 0 } else { 0, 1, 0 }))
	local turn = facing(x, cross(z, x), z)
	add(model, frame, "Cylinder", { length, width, width }, color, middle(from, to), turn)
end

-- Something round that stands up.
function CampParts.can(
	model: Model,
	frame: Frame,
	width: number,
	height: number,
	color: Color,
	at: Point
)
	CampParts.pole(model, frame, at, { at[1], at[2] + height, at[3] }, width, color)
end

-- A flat piece of cloth with three corners: two wedges, back to back.
function CampParts.triangle(
	model: Model,
	frame: Frame,
	a: Point,
	b: Point,
	c: Point,
	color: Color,
	thickness: number?
)
	-- The longest side becomes the bottom, so the third corner is above it.
	local _, ab = unit(minus(a, b))
	local _, bc = unit(minus(b, c))
	local _, ca = unit(minus(c, a))
	if bc >= ab and bc >= ca then
		a, b, c = b, c, a
	elseif ca >= ab then
		a, b, c = c, a, b
	end
	local bottom, length = unit(minus(b, a))
	local split = dot(minus(c, a), bottom)
	local foot = along(a, bottom, split)
	local up, height = unit(minus(c, foot))
	for _, half in
		{ { corner = a, long = split, side = 1 }, { corner = b, long = length - split, side = -1 } }
	do
		-- Roblox parts can't be thinner than this.
		if half.long > 0.05 then
			local z = along({ 0, 0, 0 }, bottom, half.side)
			add(
				model,
				frame,
				"Wedge",
				{ thickness or 0.14, height, half.long },
				color,
				along(middle(half.corner, foot), up, height / 2),
				facing(cross(up, z), up, z)
			)
		end
	end
end

-- Cloth made of strips. `rows` lists both ends of every seam: { left end, right end }.
function CampParts.cloth(model: Model, frame: Frame, rows: { { Point } }, cloths: { Color })
	for index = 1, #rows - 1 do
		local left, right, below = rows[index][1], rows[index][2], rows[index + 1][1]
		local x, width = unit(minus(right, left))
		local z, height = unit(minus(below, left))
		add(
			model,
			frame,
			"Block",
			{ width, 0.16, height + 0.08 },
			cloths[(index - 1) % #cloths + 1],
			middle(right, below),
			facing(x, cross(z, x), z)
		)
	end
end

-- Points from one end to the other of a cloth that hangs down a bit: { sideways, height }
function CampParts.hanging(
	from: { number },
	to: { number },
	strips: number,
	depth: number
): { { number } }
	local points = {}
	for index = 0, strips do
		local share = index / strips
		local drop = 4 * share * (1 - share) * depth
		table.insert(points, {
			from[1] + (to[1] - from[1]) * share,
			from[2] + (to[2] - from[2]) * share - drop,
		})
	end
	return points
end

-- Rope wrapped around a place where poles meet.
function CampParts.lash(model: Model, frame: Frame, at: Point, width: number)
	CampParts.box(model, frame, { width, 0.42, width }, colors.ROPE, at, 20)
end

-- A rope from a tent to a peg in the ground.
function CampParts.stake(model: Model, frame: Frame, top: Point, x: number, z: number)
	CampParts.pole(model, frame, top, { x, 0.55, z }, 0.09, colors.ROPE)
	CampParts.pole(model, frame, { x, -0.3, z }, { x, 0.9, z }, 0.42, colors.LIGHT_POLE)
end

-- Has moss on top, because bare stone is bato, which players gather.
function CampParts.mossyStone(
	model: Model,
	frame: Frame,
	x: number,
	z: number,
	size: number,
	yaw: number
)
	local box = CampParts.box
	box(model, frame, { size, size * 0.62, size * 0.85 }, colors.STONE, { x, size * 0.25, z }, yaw)
	box(
		model,
		frame,
		{ size * 0.82, size * 0.14, size * 0.7 },
		colors.MOSS,
		{ x, size * 0.6, z },
		yaw
	)
end

function CampParts.solid(frame: Frame, size: { number }, x: number, z: number, y: number?): Solid
	return {
		size = size,
		place = move(frame, { x, (y or 0) + size[2] / 2, z }),
		turn = frame.turn,
	}
end

return CampParts
