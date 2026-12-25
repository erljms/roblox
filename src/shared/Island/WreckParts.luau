--!strict
-- The beams, crates and barrels that the shipwreck is made of.

local PieceTurns = require("./PieceTurns")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model
export type Point = { number }
-- A part of the ship that lies in its own direction. Everything in it moves and turns along.
export type Frame = { place: Point, turn: PieceTurns.Turn }

local WreckParts = {}

WreckParts.colors = {
	WOOD = { 126, 92, 64 },
	OLD_WOOD = { 104, 78, 58 },
	PALE_WOOD = { 164, 132, 96 },
	DARK = { 58, 44, 38 },
	PAINT = { 62, 138, 140 },
	FADED_PAINT = { 104, 160, 156 },
	SAIL = { 232, 222, 196 },
	SAIL_SHADE = { 208, 194, 164 },
	RUST = { 142, 84, 56 },
}
local colors = WreckParts.colors

-- Where a point of a frame is in the whole model.
function WreckParts.move(frame: Frame, point: Point): Point
	local moved = {}
	for row = 1, 3 do
		local turn = frame.turn[row]
		moved[row] = frame.place[row] + turn[1] * point[1] + turn[2] * point[2] + turn[3] * point[3]
	end
	return moved
end

-- A straight beam between two points. `width` lies across it and `height` stands up.
function WreckParts.beam(
	model: Model,
	frame: Frame,
	from: Point,
	to: Point,
	width: number,
	height: number,
	color: { number }
)
	local x, y, z = to[1] - from[1], to[2] - from[2], to[3] - from[3]
	local flat = math.sqrt(x * x + z * z)
	local yaw = if flat < 0.001 then 0 else math.deg(math.atan2(-x, -z))
	local turn =
		PieceTurns.times(PieceTurns.turnY(yaw), PieceTurns.turnX(math.deg(math.atan2(y, flat))))
	table.insert(
		model,
		PieceTurns.piece(
			"Block",
			{ width, height, math.sqrt(flat * flat + y * y) },
			color,
			WreckParts.move(
				frame,
				{ (from[1] + to[1]) / 2, (from[2] + to[2]) / 2, (from[3] + to[3]) / 2 }
			),
			PieceTurns.times(frame.turn, turn)
		)
	)
end

-- A box with pale boards around its edges.
function WreckParts.crate(model: Model, frame: Frame, size: number)
	local function add(shape: { number }, at: Point, color: { number })
		local place = WreckParts.move(frame, at)
		table.insert(model, PieceTurns.piece("Block", shape, color, place, frame.turn))
	end
	add({ size, size, size }, { 0, 0, 0 }, colors.WOOD)
	for _, side in { -1, 1 } do
		add(
			{ size * 1.06, size * 0.16, size * 1.06 },
			{ 0, side * size * 0.42, 0 },
			colors.PALE_WOOD
		)
		add(
			{ size * 0.16, size * 1.04, size * 1.06 },
			{ side * size * 0.43, 0, 0 },
			colors.PALE_WOOD
		)
	end
end

-- A barrel on its side, with two rusty rings.
function WreckParts.barrel(model: Model, frame: Frame, size: number)
	local function add(length: number, width: number, along: number, color: { number })
		local place = WreckParts.move(frame, { along * size, 0, 0 })
		local shape = { length * size, width * size, width * size }
		table.insert(model, PieceTurns.piece("Cylinder", shape, color, place, frame.turn))
	end
	add(1.4, 1, 0, colors.OLD_WOOD)
	add(0.12, 1.06, -0.45, colors.RUST)
	add(0.12, 1.06, 0.45, colors.RUST)
end

return WreckParts
