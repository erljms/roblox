--!strict
-- Moves the arms, legs and heads of the merchant and the pig. First it picks a pose for what they are doing,
-- as a list of plain numbers, so the game can fade from one pose to the next. Then it works out where every
-- part goes. Places are measured from the ground under them, and z is where they face.

local CampLife = require("./CampLife")
local PieceTurns = require("./PieceTurns")
local PigShape = require("./PigShape")

type State = CampLife.State
type Turn = PieceTurns.Turn
-- Angles are in degrees. An arm or leg that hangs down is 0, and one that points forward is 90.
export type Pose = { [string]: number }
export type Placed = { model: string, place: { number }, turn: Turn }

local PeopleRig = {}

local NONE = PieceTurns.turnY(0)
-- Studs for two steps.
local MERCHANT_STRIDE = 4
local PIG_STRIDE = 2.6 * PigShape.scale

-- What the merchant holds for each job.
PeopleRig.tools = {
	Feed = "Bucket",
	Sweep = "Broom",
	Tend = "Stick",
	Douse = "WaterBucket",
	Load = "Sack",
} :: { [string]: string }

-- Goes up and down between -1 and 1, this many times per second.
local function wave(seconds: number, perSecond: number): number
	return math.sin(seconds * perSecond * 2 * math.pi)
end

function PeopleRig.merchantPose(state: State): Pose
	local seconds = state.seconds
	local pose: Pose = {
		lean = 0,
		lift = 0,
		headDown = 0,
		headSide = 0,
		leftArm = 0,
		leftOut = 4,
		rightArm = 0,
		rightOut = 4,
		leftLeg = 0,
		rightLeg = 0,
		-- How far the knees bend back.
		knees = 0,
		tool = 0,
	}
	local activity = state.activity
	if activity == "Walk" then
		local step = math.sin(state.walked / MERCHANT_STRIDE * 2 * math.pi)
		pose.leftLeg, pose.rightLeg = step * 27, step * -27
		pose.leftArm, pose.rightArm = step * -30, step * 30
		pose.lift = math.abs(step) * -0.12
		pose.lean = 4
	elseif activity == "Feed" then
		-- Shakes food out of the bucket.
		pose.lean, pose.headDown = 14, 18
		pose.rightArm = 62 + wave(seconds, 1.2) * 8
		pose.leftArm = 38
		pose.tool = 25 + wave(seconds, 1.2) * 14
	elseif activity == "Sweep" then
		local sweep = wave(seconds, 0.7)
		pose.lean, pose.headDown = 10, 16
		pose.rightArm, pose.leftArm = 48 + sweep * 14, 56 + sweep * 14
		pose.rightOut, pose.leftOut = -14, -16
		pose.tool = -18 - sweep * 20
		pose.headSide = sweep * 8
	elseif activity == "Greet" then
		-- Waves at everybody who comes from the river.
		pose.leftArm, pose.leftOut = 8, 150 + wave(seconds, 1.5) * 16
		pose.headSide = wave(seconds, 0.2) * 25
		pose.lift = math.abs(wave(seconds, 0.75)) * 0.06
	elseif activity == "Arrange" then
		-- Takes something with one hand and then with the other.
		local reach = wave(seconds, 0.45)
		pose.lean = 9
		pose.rightArm, pose.leftArm = 72 + reach * 24, 72 - reach * 24
		pose.headSide, pose.headDown = reach * -16, 8 - math.abs(reach) * 6
	elseif activity == "Check" then
		pose.lean = 24 + wave(seconds, 0.3) * 6
		pose.headDown = 14
		pose.headSide = wave(seconds, 0.3) * 26
		pose.rightArm, pose.leftArm = 66 + wave(seconds, 0.9) * 10, 52
	elseif activity == "Tend" then
		pose.lean, pose.headDown = 20, 8
		pose.rightArm = 62 + wave(seconds, 0.8) * 9
		pose.leftArm, pose.leftOut = -12, 14
		pose.tool = -52 + wave(seconds, 0.8) * 9
	elseif activity == "Sit" then
		-- Together these put the feet flat on the ground, with the hips on a log of SEAT_HEIGHT in CampShape.
		pose.lift = -0.62
		pose.leftLeg, pose.rightLeg, pose.knees = 68, 68, 68
		pose.lean = 5
		-- Warms the hands, then looks around.
		local isWarming = seconds < 6
		pose.leftArm = if isWarming then 68 + wave(seconds, 0.5) * 5 else 30
		pose.rightArm = if isWarming then 68 - wave(seconds, 0.5) * 5 else 30
		pose.headSide = if isWarming then 0 else wave(seconds, 0.25) * 32
	elseif activity == "Douse" then
		-- Swings the bucket back, and then empties it over the fire.
		local pour = math.clamp((seconds - 0.7) / 0.5, 0, 1)
		pose.lean, pose.headDown = 4 + pour * 18, 14
		pose.rightArm, pose.leftArm = -20 + pour * 100, -10 + pour * 80
		pose.tool = -15 + pour * 125
	elseif activity == "Pack" then
		-- Pulls things down from the stall, quicker than on a normal day.
		local reach = wave(seconds, 1.1)
		pose.lean = 12
		pose.rightArm, pose.leftArm = 80 + reach * 45, 80 - reach * 45
		pose.headSide, pose.headDown = reach * -14, 4
	elseif activity == "Load" then
		-- Lifts something up to the pig's back, or takes it down.
		local lift = 0.5 - 0.5 * math.cos(seconds * 0.7 * 2 * math.pi)
		pose.lean, pose.headDown = 12 - lift * 8, 10 - lift * 22
		pose.rightArm, pose.leftArm = 45 + lift * 75, 45 + lift * 75
		pose.rightOut, pose.leftOut = -8, -8
	elseif activity == "Close" then
		-- Draws both curtains together, and then ties them.
		local pull = math.clamp(seconds / 1.6, 0, 1)
		pose.lean = 8
		pose.rightArm = 105 - pull * 30 + wave(seconds, 1.6) * 8
		pose.leftArm = 105 - pull * 30 - wave(seconds, 1.6) * 8
		pose.rightOut, pose.leftOut = 45 - pull * 57, 45 - pull * 57
	elseif activity == "Tie" then
		pose.lean, pose.headDown = 30, 12
		pose.rightArm, pose.leftArm = 60 + wave(seconds, 2) * 10, 60 - wave(seconds, 2) * 10
	end
	-- Breathing, so nobody ever stands completely still.
	pose.lean += wave(seconds, 0.3) * 1.2
	return pose
end

-- Turns the head to `yaw`, measured from where the body faces, and waves a hand.
function PeopleRig.waveAt(pose: Pose, yaw: number, seconds: number)
	pose.headSide = math.clamp(yaw, -65, 65)
	pose.headDown = 0
	pose.leftArm, pose.leftOut = 8, 150 + wave(seconds, 1.7) * 18
end

function PeopleRig.pigPose(state: State): Pose
	local seconds = state.seconds
	local pose: Pose = {
		lift = 0,
		headDown = 0,
		headSide = 0,
		tail = wave(seconds, 0.6) * 12,
		frontLegs = 0,
		step = 0,
	}
	local activity = state.activity
	if activity == "Walk" then
		pose.step = math.sin(state.walked / PIG_STRIDE * 2 * math.pi) * 24
		pose.headDown = math.sin(state.walked / PIG_STRIDE * 4 * math.pi) * 4
		pose.tail = wave(seconds, 2) * 22
	elseif activity == "Eat" then
		pose.headDown = 34 + wave(seconds, 1.4) * 7
		pose.tail = wave(seconds, 2.5) * 30
	elseif activity == "Sniff" then
		pose.headDown = 40 + wave(seconds, 2.2) * 4
		pose.headSide = wave(seconds, 0.35) * 22
	elseif activity == "Look" then
		pose.headDown = -8
		pose.headSide = wave(seconds, 0.22) * 34
	elseif activity == "Nap" then
		-- Lies down with its legs out, and breathes slowly.
		pose.lift = -0.85 * PigShape.scale + wave(seconds, 0.25) * 0.04
		pose.frontLegs = 78
		pose.headDown = 14 + wave(seconds, 0.25) * 2
		pose.tail = 0
	end
	return pose
end

-- Goes `share` of the way from one pose to the other.
function PeopleRig.fade(from: Pose, to: Pose, share: number): Pose
	local pose: Pose = {}
	for name, value in to do
		local before = from[name] or value
		pose[name] = before + (value - before) * share
	end
	return pose
end

local function add(a: { number }, turn: Turn, b: { number }): { number }
	return {
		a[1] + turn[1][1] * b[1] + turn[1][2] * b[2] + turn[1][3] * b[3],
		a[2] + turn[2][1] * b[1] + turn[2][2] * b[2] + turn[2][3] * b[3],
		a[3] + turn[3][1] * b[1] + turn[3][2] * b[2] + turn[3][3] * b[3],
	}
end

local function limb(from: Turn, forward: number, out: number): Turn
	return PieceTurns.times(
		from,
		PieceTurns.times(PieceTurns.turnZ(out), PieceTurns.turnX(-forward))
	)
end

-- `face` is the name of a face, and `tool` of something from `tools`, or nil. The last answer is where the hand
-- is that holds the leash.
function PeopleRig.merchant(pose: Pose, face: string, tool: string?): ({ Placed }, { number })
	local hips = { 0, 2 + pose.lift, 0 }
	local body = PieceTurns.turnX(pose.lean)
	local neck = add(hips, body, { 0, 2.1, 0 })
	local head = PieceTurns.times(
		body,
		PieceTurns.times(PieceTurns.turnY(pose.headSide), PieceTurns.turnX(pose.headDown))
	)
	local leftArm = limb(body, pose.leftArm, -pose.leftOut)
	local rightArm = limb(body, pose.rightArm, pose.rightOut)
	local leftShoulder = add(hips, body, { -1.36, 1.7, 0 })
	local rightShoulder = add(hips, body, { 1.36, 1.7, 0 })
	local rightHand = add(rightShoulder, rightArm, { 0, -1.6, 0 })
	local placed: { Placed } = {
		{ model = "Torso", place = hips, turn = body },
		{ model = "Head", place = neck, turn = head },
		{ model = "Hat", place = neck, turn = head },
		{ model = face, place = neck, turn = head },
		{ model = "Arm", place = leftShoulder, turn = leftArm },
		{ model = "Arm", place = rightShoulder, turn = rightArm },
	}
	for _, side in { -1, 1 } do
		local forward = if side < 0 then pose.leftLeg else pose.rightLeg
		local thigh = limb(NONE, forward, 0)
		local hip = { side * 0.5, hips[2], 0 }
		table.insert(placed, { model = "Thigh", place = hip, turn = thigh })
		table.insert(placed, {
			model = "Shin",
			place = add(hip, thigh, { 0, -1, 0 }),
			turn = limb(NONE, forward - pose.knees, 0),
		})
	end
	if tool then
		-- Hangs straight down from the hand, whatever the arm does.
		table.insert(
			placed,
			{ model = tool, place = rightHand, turn = PieceTurns.turnX(pose.tool) }
		)
	end
	return placed, rightHand
end

-- `face` is the name of a face. The last answer is where the leash is tied to its collar.
function PeopleRig.pig(pose: Pose, face: string, hasPacks: boolean?): ({ Placed }, { number })
	local joints = PigShape.joints
	local body = { 0, pose.lift, 0 }
	local head = PieceTurns.times(PieceTurns.turnY(pose.headSide), PieceTurns.turnX(pose.headDown))
	local neck = add(body, NONE, joints.head)
	local placed: { Placed } = {
		{ model = "PigBody", place = body, turn = NONE },
		{ model = "PigStall", place = body, turn = NONE },
		{ model = "PigHead", place = neck, turn = head },
		{ model = face, place = neck, turn = head },
		{
			model = "PigTail",
			place = add(body, NONE, joints.tail),
			turn = PieceTurns.turnY(pose.tail),
		},
	}
	for _, side in { -1, 1 } do
		for _, front in { -1, 1 } do
			local at = { side * joints.leg[1], joints.leg[2] + pose.lift, front * joints.leg[3] }
			local forward = side * front * pose.step + front * pose.frontLegs
			table.insert(placed, { model = "PigLeg", place = at, turn = limb(NONE, forward, 0) })
		end
	end
	if hasPacks then
		table.insert(placed, { model = "PigPacks", place = body, turn = NONE })
	end
	return placed, add(body, NONE, joints.collar)
end

return PeopleRig
