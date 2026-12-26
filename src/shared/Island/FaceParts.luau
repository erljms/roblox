--!strict
-- What the moving faces of the merchant and the dogs share: small blocks that each have their own size and place,
-- and how they blink. Every color is one block model of 1 stud, and the client gives each copy its size.

local CampParts = require("./CampParts")
local PeopleRig = require("./PeopleRig")
local PieceTurns = require("./PieceTurns")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model
type Placed = PeopleRig.Placed

-- One block of a face, measured from the ground under someone who stands still. Angles are in degrees.
export type Block = {
	model: string,
	size: { number },
	at: CampParts.Point,
	roll: number?,
	yaw: number?,
}

local FaceParts = {}

function FaceParts.cube(color: { number }): Model
	local model: Model = {}
	CampParts.box(model, CampParts.joint(0, 0, 0), { 1, 1, 1 }, color, { 0, 0, 0 })
	return model
end

-- Puts blocks on a head that turns around `joint`.
function FaceParts.place(
	blocks: { Block },
	joint: CampParts.Point,
	head: CampParts.Frame
): { Placed }
	local placed: { Placed } = {}
	for index, block in blocks do
		local at = block.at
		local turn =
			PieceTurns.times(PieceTurns.turnY(block.yaw or 0), PieceTurns.turnZ(block.roll or 0))
		placed[index] = {
			model = block.model,
			place = CampParts.move(head, { at[1] - joint[1], at[2] - joint[2], at[3] - joint[3] }),
			turn = PieceTurns.times(head.turn, turn),
			size = block.size,
		}
	end
	return placed
end

-- Goes slowly between -1 and 1.
function FaceParts.wave(time: number, seconds: number): number
	return math.sin(time / seconds * 2 * math.pi)
end

-- How far the eyes are closed, from 0 to 1. They close and open softly, once in every `every` seconds.
function FaceParts.blink(time: number, every: number, long: number): number
	local since = time % every
	return if since < long then math.sin(since / long * math.pi) ^ 2 else 0
end

return FaceParts
