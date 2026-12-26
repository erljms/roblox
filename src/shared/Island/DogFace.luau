--!strict
-- The faces of the merchant's two dogs: their eyes, brows, mouth, tongue and ears. Like a pose, a face is a list of
-- plain numbers that slowly fades into the next one. DogRig puts the parts on the head.

local CampLife = require("./CampLife")
local CampParts = require("./CampParts")
local DogParts = require("./DogParts")
local FaceParts = require("./FaceParts")
local PeopleRig = require("./PeopleRig")
local PieceTurns = require("./PieceTurns")

type Dog = DogParts.Dog
type Placed = PeopleRig.Placed
type Point = CampParts.Point
type State = CampLife.State
export type Look = PeopleRig.Pose

local DogFace = {}

-- How often it barks, and how long its mouth stays open each time.
DogFace.BARK_SECONDS, DogFace.BARK_OPEN = 0.75, 0.3

local SIDES = { -1, 1 }
local BLINK_LONG = 0.55
-- How far a dog opens its mouth for a bark, in degrees.
local BARK_JAW = 24
-- What walking and running does to loose ears.
local EAR_SWING = { Walk = 4, Run = 9 } :: { [string]: number }

function DogFace.look(dog: Dog, state: State, time: number): Look
	local wave = FaceParts.wave
	local activity = state.activity
	local isAsleep = activity == "Nap"
	local swing = EAR_SWING[activity] or 1.5
	local pant = if activity == "Run" then 0.7 elseif activity == "Walk" then 1.3 else 2.4
	local look: Look = {
		asleep = if isAsleep then 1 else 0,
		brow = if isAsleep then -0.03 else 0.02 + wave(time, 7) * 0.03,
		-- How far the mouth is open in degrees, and how far the tongue hangs out, from 0 to 1.
		jaw = if isAsleep then 0 else 4 + wave(time, pant) * 3,
		tongue = if isAsleep or activity == "Eat" or activity == "Sniff" then 0 else 1,
		-- How far each ear turns out.
		earLeft = wave(time, 5.3) * 3 + math.abs(wave(state.walked, dog.stride)) * swing,
		earRight = wave(time, 6.7) * 3 + math.abs(wave(state.walked, dog.stride)) * swing,
	}
	if isAsleep then
		look.earLeft, look.earRight = 0, 0
	elseif activity == "Bark" or activity == "Look" then
		-- Pricks up its ears.
		look.earLeft -= 4
		look.earRight -= 4
	end
	return look
end

function DogFace.isBarking(state: State): boolean
	return state.activity == "Bark" and state.seconds % DogFace.BARK_SECONDS < DogFace.BARK_OPEN
end

-- The parts on a head. Blinks and barks are added here, because they are too quick to fade.
function DogFace.place(
	dog: Dog,
	look: Look,
	head: CampParts.Frame,
	state: State,
	time: number
): { Placed }
	local face, joints, name = dog.face, dog.joints, dog.name
	local placed: { Placed } = {}
	-- `from` is the joint that the part was drawn around.
	local function add(part: string, from: Point, turn: PieceTurns.Turn, slide: Point?)
		local by = slide or { 0, 0, 0 }
		table.insert(placed, {
			model = name .. part,
			place = CampParts.move(head, {
				from[1] - joints.head[1] + by[1],
				from[2] - joints.head[2] + by[2],
				from[3] - joints.head[3] + by[3],
			}),
			turn = PieceTurns.times(head.turn, turn),
		})
	end
	local level = PieceTurns.turnY(0)

	local jaw, tongue = look.jaw, look.tongue
	if DogFace.isBarking(state) then
		local since = state.seconds % DogFace.BARK_SECONDS / DogFace.BARK_OPEN
		jaw += math.sin(since * math.pi) * BARK_JAW
	end
	local open = PieceTurns.turnX(jaw)
	add("Jaw", face.jaw, open)
	-- Slides back into the mouth.
	if tongue > 0.05 then
		add("Tongue", face.jaw, open, { 0, 0, (tongue - 1) * face.tongueSlide })
	end
	add("EarLeft", { -face.ear[1], face.ear[2], face.ear[3] }, PieceTurns.turnZ(-look.earLeft))
	add("EarRight", face.ear, PieceTurns.turnZ(look.earRight))
	add("Brows", joints.head, level, { 0, look.brow * face.browLift, 0 })

	local blink = FaceParts.blink(time, face.blinkEvery, BLINK_LONG) * (1 - look.asleep)
	if face.cheeks then
		-- Pushed up over the eyes from below: a little for a smile, more for a blink. Asleep they are above the
		-- middle, so only the round bottom of each eye shows.
		local awake = face.cheeks.smile + (face.cheeks.blink - face.cheeks.smile) * blink
		local up = awake + (face.cheeks.asleep - awake) * look.asleep
		add("Cheeks", joints.head, level, { 0, up, 0 })
	end
	local lids = face.lids
	if lids then
		local tall = lids.tall * math.max(blink, look.asleep)
		if tall > 0.01 then
			local blocks: { FaceParts.Block } = {}
			for index, side in SIDES do
				blocks[index] = {
					model = name .. "Lid",
					size = { lids.wide, tall, 0.05 },
					at = { side * lids.top[1], lids.top[2] - tall / 2, lids.top[3] },
				}
			end
			for _, item in FaceParts.place(blocks, joints.head, head) do
				table.insert(placed, item)
			end
		end
	end
	return placed
end

return DogFace
