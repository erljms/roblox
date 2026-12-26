--!strict
-- What both of the merchant's dogs are drawn with. Each part of a dog is made around the joint where DogRig
-- turns it. Places are measured from the ground under the dog, and z is where it faces.

local CampParts = require("./CampParts")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model
type Point = CampParts.Point
type Color = { number }

-- `hips` and `shoulders` have the same height. The legs are at `side` studs from the middle.
export type Joints = {
	hips: Point,
	shoulders: Point,
	side: number,
	-- Where the neck starts, and where the head sits on it.
	neck: Point,
	head: Point,
	tail: Point,
	-- Half as thick as a paw, for lying down with the legs flat on the ground.
	paw: number,
}
-- The moving parts of its face: see DogFace.
export type Face = {
	-- Where its lower jaw and its right ear turn.
	jaw: Point,
	ear: Point,
	-- How far its tongue slides back into its mouth.
	tongueSlide: number,
	-- How much its brows move. A smaller dog has smaller moves.
	browLift: number,
	blinkEvery: number,
	-- A dog closes its eyes with its cheeks, or with lids. These are heights of the cheeks.
	cheeks: { smile: number, blink: number, asleep: number }?,
	-- `top` is the top of the right eye.
	lids: { top: Point, wide: number, tall: number }?,
}
export type Dog = {
	-- The names of its models begin with this.
	name: string,
	models: { [string]: Model },
	joints: Joints,
	face: Face,
	-- Studs for two steps.
	stride: number,
	-- How far its hips go down when it lies on its belly, and when it sits.
	lieDrop: number,
	sitDrop: number,
}

local DogParts = {}

DogParts.EYE = { 30, 22, 22 }
DogParts.NOSE = { 40, 30, 32 }
DogParts.MOUTH = { 104, 40, 46 }
DogParts.TONGUE = { 232, 112, 120 }

local function frameAt(at: Point): CampParts.Frame
	return CampParts.joint(at[1], at[2], at[3])
end

-- Draws into one model, around one joint.
function DogParts.pen(model: Model, around: Point)
	local frame = frameAt(around)
	local pen = {}

	function pen.box(
		size: { number },
		color: Color,
		at: Point,
		yaw: number?,
		lean: number?,
		roll: number?
	)
		CampParts.box(model, frame, size, color, at, yaw, lean, roll)
	end

	function pen.pole(from: Point, to: Point, width: number, color: Color)
		CampParts.pole(model, frame, from, to, width, color)
	end

	-- A round spot that looks forward, `thick` deep.
	function pen.disc(width: number, color: Color, x: number, y: number, z: number, thick: number)
		CampParts.pole(model, frame, { x, y, z - thick / 2 }, { x, y, z + thick / 2 }, width, color)
	end

	function pen.triangle(a: Point, b: Point, c: Point, color: Color, thick: number)
		CampParts.triangle(model, frame, a, b, c, color, thick)
	end

	return pen
end

return DogParts
