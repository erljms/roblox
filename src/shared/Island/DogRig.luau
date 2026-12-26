--!strict
-- Moves the legs, necks, heads and tails of the merchant's two dogs. Works like PeopleRig: first a pose, as plain
-- numbers that can fade into the next pose, and then the place of every part.

local CampLife = require("./CampLife")
local CampParts = require("./CampParts")
local DogParts = require("./DogParts")
local PeopleRig = require("./PeopleRig")
local PieceTurns = require("./PieceTurns")

type Dog = DogParts.Dog
type Placed = PeopleRig.Placed
type Point = CampParts.Point
type Pose = PeopleRig.Pose
type State = CampLife.State
type Turn = PieceTurns.Turn

local DogRig = {}

local LEVEL = PieceTurns.turnY(0)
-- How often it barks, and how long its mouth stays open each time.
local BARK_SECONDS, BARK_OPEN = 0.75, 0.3

local function wave(seconds: number, perSecond: number): number
	return math.sin(seconds * perSecond * 2 * math.pi)
end

-- How far forward a leg has to point, so its paw is on the ground when its joint is this much lower.
local function bent(dog: Dog, drop: number): number
	local long, paw = dog.joints.hips[2], dog.joints.paw
	if drop <= 0 then
		return 0
	end
	local reach = math.sqrt(long * long + paw * paw)
	return math.deg(math.atan2(paw, long) + math.acos(math.clamp((long - drop) / reach, 0, 1)))
end

-- Tips the body, so its front is `rise` studs higher than its hips.
local function tip(dog: Dog, rise: number): number
	local long = dog.joints.shoulders[3] - dog.joints.hips[3]
	return math.deg(math.asin(rise / long))
end

local function setLegs(pose: Pose, front: number, back: number)
	pose.frontLeft, pose.frontRight = front, front
	pose.backLeft, pose.backRight = back, back
end

local function lie(dog: Dog, pose: Pose)
	pose.lift = -dog.lieDrop
	local forward = bent(dog, dog.lieDrop)
	setLegs(pose, forward, forward)
end

function DogRig.isBarking(state: State): boolean
	return state.activity == "Bark" and state.seconds % BARK_SECONDS < BARK_OPEN
end

function DogRig.pose(dog: Dog, state: State): Pose
	local seconds = state.seconds
	local pose: Pose = {
		-- How high the hips are, and how far the front is tipped up.
		lift = 0,
		tip = 0,
		neckDown = 0,
		headDown = wave(seconds, 0.3) * 1.5,
		headSide = 0,
		headTilt = 0,
		tail = wave(seconds, 0.8) * 16,
		frontLeft = 0,
		frontRight = 0,
		backLeft = 0,
		backRight = 0,
	}
	local activity = state.activity
	local steps = state.walked / dog.stride * 2 * math.pi
	if activity == "Walk" then
		local step = math.sin(steps) * 24
		pose.frontLeft, pose.backRight = step, step
		pose.frontRight, pose.backLeft = -step, -step
		pose.lift = math.abs(math.sin(steps)) * -0.05 * dog.joints.hips[2]
		pose.headDown = math.sin(steps * 2) * 3
		pose.tail = wave(seconds, 1.2) * 22
	elseif activity == "Run" then
		-- Both front legs reach out together, and then both back legs push off.
		local reach = math.sin(steps)
		pose.frontLeft, pose.frontRight = reach * 48, math.sin(steps - 0.5) * 48
		pose.backLeft, pose.backRight = reach * -44, math.sin(steps - 0.5) * -44
		pose.lift = math.max(math.cos(steps), 0) * 0.22 * dog.joints.hips[2]
		pose.tip = math.cos(steps) * 9
		pose.headDown = math.cos(steps) * 5
		pose.neckDown = 12
		pose.tail = wave(seconds, 3) * 18
	elseif activity == "Eat" then
		pose.neckDown = 92 + wave(seconds, 1.3) * 5
		pose.headDown = 42 + wave(seconds, 1.3) * 5
		pose.tail = wave(seconds, 2) * 28
	elseif activity == "Sniff" then
		pose.neckDown = 88 + wave(seconds, 0.4) * 6
		pose.headDown = 30 + wave(seconds, 2.4) * 4
		pose.headSide = wave(seconds, 0.4) * 26
	elseif activity == "Sit" then
		pose.lift = -dog.sitDrop
		pose.tip = tip(dog, dog.sitDrop)
		setLegs(pose, 0, bent(dog, dog.sitDrop))
		pose.neckDown = -14
		pose.headSide = wave(seconds, 0.2) * 24
		pose.headTilt = wave(seconds, 0.17) * 12
	elseif activity == "Rest" then
		lie(dog, pose)
		pose.headSide = wave(seconds, 0.12) * 34
		pose.tail = wave(seconds, 0.5) * 20
	elseif activity == "Nap" then
		lie(dog, pose)
		-- Its chin is on its paws, and it breathes slowly.
		pose.lift += wave(seconds, 0.25) * 0.03
		pose.neckDown = 74 + wave(seconds, 0.25) * 1.5
		pose.headDown = 4
		pose.tail = 0
	elseif activity == "Bark" then
		-- Jumps up a little with its front legs at every bark.
		local since = seconds % BARK_SECONDS
		local hop = math.max(math.sin(since / BARK_OPEN * math.pi), 0)
		if since > BARK_OPEN then
			hop = 0
		end
		pose.tip = hop * 14
		pose.frontLeft, pose.frontRight = hop * 22, hop * 22
		pose.headDown = -10 - hop * 14
		pose.tail = wave(seconds, 3) * 30
	elseif activity == "Play" then
		-- Its chest down and its tail up: "come and play!"
		local drop = dog.joints.hips[2] * 0.5
		pose.tip = -tip(dog, drop)
		local forward = bent(dog, drop)
		setLegs(pose, forward, 0)
		pose.neckDown = -30
		pose.headTilt = wave(seconds, 0.7) * 14
		pose.tail = wave(seconds, 3.5) * 36
	elseif activity == "Look" then
		pose.headSide = wave(seconds, 0.2) * 34
	end
	return pose
end

-- Which face goes with what it is doing now.
function DogRig.face(dog: Dog, state: State): string
	local name = dog.name .. "Face"
	local special = if state.activity == "Nap"
		then name .. "Asleep"
		elseif DogRig.isBarking(state) then name .. "Bark"
		else name
	return if dog.models[special] then special else name
end

local function minus(a: Point, b: Point): Point
	return { a[1] - b[1], a[2] - b[2], a[3] - b[3] }
end

-- `worn` are names of more models on its back.
function DogRig.place(dog: Dog, pose: Pose, face: string, worn: { string }): { Placed }
	local joints, name = dog.joints, dog.name
	local hips = { 0, joints.hips[2] + pose.lift, joints.hips[3] }
	local back: Turn = PieceTurns.turnX(-pose.tip)
	local body: CampParts.Frame = { place = hips, turn = back }

	local neckTurn = PieceTurns.turnX(pose.neckDown - pose.tip * 0.4)
	local neck = CampParts.move(body, minus(joints.neck, joints.hips))
	local head = CampParts.move({ place = neck, turn = neckTurn }, minus(joints.head, joints.neck))
	local headTurn = PieceTurns.times(
		PieceTurns.turnY(pose.headSide),
		PieceTurns.times(PieceTurns.turnX(pose.headDown), PieceTurns.turnZ(pose.headTilt))
	)
	local placed: { Placed } = {
		{ model = name .. "Body", place = hips, turn = back },
		{ model = name .. "Neck", place = neck, turn = neckTurn },
		{ model = name .. "Head", place = head, turn = headTurn },
		{ model = face, place = head, turn = headTurn },
		{
			model = name .. "Tail",
			place = CampParts.move(body, minus(joints.tail, joints.hips)),
			turn = PieceTurns.times(back, PieceTurns.turnY(pose.tail)),
		},
	}
	for _, model in worn do
		table.insert(placed, { model = model, place = hips, turn = back })
	end
	for _, leg in
		{
			{ part = "FrontLeg", side = -1, from = joints.shoulders, forward = pose.frontLeft },
			{ part = "FrontLeg", side = 1, from = joints.shoulders, forward = pose.frontRight },
			{ part = "BackLeg", side = -1, from = joints.hips, forward = pose.backLeft },
			{ part = "BackLeg", side = 1, from = joints.hips, forward = pose.backRight },
		}
	do
		local from = minus(leg.from, joints.hips)
		table.insert(placed, {
			model = name .. leg.part,
			place = CampParts.move(body, { leg.side * joints.side, from[2], from[3] }),
			turn = PieceTurns.times(LEVEL, PieceTurns.turnX(-leg.forward)),
		})
	end
	return placed
end

return DogRig
