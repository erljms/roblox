--!strict
-- What the watchman on the siren tower does. He walks around the platform and looks out on every side. When a
-- typhoon is coming he runs to the siren and cranks it, and during the typhoon he crouches in the cabin.
-- It only depends on the time, so all players see the same and the server sends nothing for it.
--
-- Places are measured from the middle of the platform, z is the front, and a `yaw` of 0 looks that way.

local PeopleRig = require("./PeopleRig")
local PieceTurns = require("./PieceTurns")
local SirenTowerShape = require("./SirenTowerShape")
local WatchmanShape = require("./WatchmanShape")

export type Mode = "Watch" | "Siren" | "Storm"
export type Activity = "Look" | "Binoculars" | "Walk" | "Crank" | "Crouch"
export type State = {
	x: number,
	z: number,
	yaw: number,
	activity: Activity,
	-- Since this activity began.
	seconds: number,
	-- Studs, for the legs.
	walked: number,
	isWorried: boolean,
}

local Watchman = {}

-- The model of the siren's handle.
Watchman.CRANK = "Crank"

-- His round follows a square, halfway between the cabin and the railing.
local ROUND = 5.2
local SIDE = 2 * ROUND
local LAP = 4 * SIDE
-- At the middle of each side he stops. The first is behind the siren.
local STOP_SECONDS = 14
local LIFT_AT, LOWER_AT = 4.5, 10.5
local WALK_SPEED = 3
local LEG_SECONDS = STOP_SECONDS + SIDE / WALK_SPEED
local RUN_SPEED = 9
-- How long he takes to get back to his round after a storm.
local RETURN_SECONDS = 9
-- Where he crouches, and how fast he goes in and out.
local CROUCH_Z = 0.2
local DOOR_SPEED = 5
local DOOR_SECONDS = (ROUND - CROUCH_Z) / DOOR_SPEED
local STRIDE = 4
local TURNS_PER_SECOND = 0.8
local ARM_LENGTH = 1.6
-- From the ground to his hips, and from there to his shoulders.
local HIPS_Y, SHOULDER_UP, SHOULDER_SIDE = 2, 1.7, 1.36

function Watchman.modeOf(weather: string): Mode
	if weather == "Siren" then
		return "Siren"
	elseif weather == "Typhoon" or weather == "Eye" then
		return "Storm"
	end
	return "Watch"
end

-- A place on his round, `along` studs from the siren, and the way out from there.
local function onRound(along: number): (number, number, number)
	local side = math.floor((along + ROUND) / SIDE)
	local sideways = along - side * SIDE
	local yaw = side * 90
	local sin, cos = math.sin(math.rad(yaw)), math.cos(math.rad(yaw))
	return cos * sideways + sin * ROUND, cos * ROUND - sin * sideways, yaw
end

-- How far he has walked on his rounds, and how long he has been at a stop, or nil on the way to the next.
local function roundAt(now: number): (number, number?)
	local legs = math.floor(now / LEG_SECONDS)
	local seconds = now - legs * LEG_SECONDS
	if seconds < STOP_SECONDS then
		return legs * SIDE, seconds
	end
	return legs * SIDE + (seconds - STOP_SECONDS) * WALK_SPEED, nil
end

-- The shortest way back to the siren, below 0 if that is the other way around.
local function fromSiren(along: number): number
	return (along + LAP / 2) % LAP - LAP / 2
end

local function walking(along: number, isForward: boolean): State
	local x, z, yaw = onRound(along)
	return {
		x = x,
		z = z,
		yaw = yaw + (if isForward then 90 else -90),
		activity = "Walk",
		seconds = 0,
		walked = math.abs(along),
		isWorried = false,
	}
end

local function throughDoor(z: number, yaw: number): State
	return {
		x = 0,
		z = z,
		yaw = yaw,
		activity = "Walk",
		seconds = 0,
		walked = math.abs(z),
		isWorried = false,
	}
end

local function watch(since: number, now: number): State
	if since < DOOR_SECONDS then
		return throughDoor(CROUCH_Z + since * DOOR_SPEED, 0)
	end
	local along, stopped = roundAt(now)
	local outside = since - DOOR_SECONDS
	if outside < RETURN_SECONDS then
		-- Catches up with his round, bit by bit.
		local atStart = roundAt(now - outside)
		local share = outside / RETURN_SECONDS
		local goal = fromSiren(atStart) + along - atStart
		local state = walking(goal * share, goal >= 0)
		if math.abs(goal) < 0.5 then
			state.activity, state.yaw = "Look", 0
		end
		return state
	end
	if stopped == nil then
		return walking(along, true)
	end
	local x, z, yaw = onRound(along)
	local isLooking = stopped >= LIFT_AT and stopped < LOWER_AT
	return {
		x = x,
		z = z,
		-- Turns slowly while he looks through them.
		yaw = yaw + (if isLooking then math.sin((stopped - LIFT_AT) * 0.9) * 24 else 0),
		activity = if isLooking then "Binoculars" else "Look",
		seconds = stopped,
		walked = 0,
		isWorried = false,
	}
end

-- `since` is how long ago this mode began, and `now` the server's time.
function Watchman.at(mode: Mode, since: number, now: number): State
	if mode == "Watch" then
		return watch(since, now)
	elseif mode == "Siren" then
		local start = if since == math.huge then 0 else fromSiren(roundAt(now - since))
		local left = math.abs(start) - since * RUN_SPEED
		if left > 0 then
			local state = walking(math.sign(start) * left, start < 0)
			state.isWorried = true
			return state
		end
		return {
			x = 0,
			z = ROUND,
			yaw = 0,
			activity = "Crank",
			-- Goes by the server's time, so it turns the same for everyone.
			seconds = now % (1000 / TURNS_PER_SECOND),
			walked = 0,
			isWorried = true,
		}
	end
	local z = ROUND - since * DOOR_SPEED
	if z > CROUCH_Z then
		local state = throughDoor(z, 180)
		state.isWorried = true
		return state
	end
	return {
		x = 0,
		z = CROUCH_Z,
		yaw = 0,
		activity = "Crouch",
		seconds = now % 1000,
		walked = 0,
		isWorried = true,
	}
end

function Watchman.tool(state: State): string?
	return if state.activity == "Binoculars" then "Binoculars" else nil
end

function Watchman.face(state: State): string
	return if state.isWorried then "FaceWorried" else "FaceCalm"
end

-- How far the handle has turned, in degrees. 0 hangs down.
function Watchman.crankAngle(state: State): number
	return if state.activity == "Crank" then state.seconds * TURNS_PER_SECOND * 360 % 360 else 0
end

-- The middle of the handle's grip. The height is above the floor.
function Watchman.gripAt(angle: number): { number }
	local axle, radius = SirenTowerShape.CRANK, WatchmanShape.CRANK_RADIUS
	local turned = math.rad(angle)
	return {
		axle.x + WatchmanShape.GRIP_LENGTH * 0.6,
		axle.y - SirenTowerShape.FLOOR_Y - radius * math.cos(turned),
		axle.z - radius * math.sin(turned),
	}
end

-- Leans forward until the right hand is on the grip. Returns the lean and the angles of the arm.
local function reach(grip: { number }): (number, number, number)
	local lean = 0
	local way = { 0, 0, 0 }
	for degrees = 0, 40 do
		lean = degrees
		local tilt = math.rad(degrees)
		way = {
			grip[1] - SHOULDER_SIDE,
			grip[2] - HIPS_Y - SHOULDER_UP * math.cos(tilt),
			grip[3] - ROUND - SHOULDER_UP * math.sin(tilt),
		}
		if math.sqrt(way[1] ^ 2 + way[2] ^ 2 + way[3] ^ 2) <= ARM_LENGTH then
			break
		end
	end
	-- The arm turns with the body, so take the lean out again.
	local back = PieceTurns.turnX(-lean)
	local y = back[2][2] * way[2] + back[2][3] * way[3]
	local z = back[3][2] * way[2] + back[3][3] * way[3]
	local length = math.sqrt(way[1] ^ 2 + y * y + z * z)
	return lean,
		math.deg(math.asin(math.clamp(z / length, -1, 1))),
		math.deg(math.atan2(way[1], -y))
end

function Watchman.pose(state: State): PeopleRig.Pose
	local seconds = state.seconds
	local pose: PeopleRig.Pose = {
		lean = 0,
		lift = 0,
		headDown = 0,
		headSide = 0,
		leftArm = 0,
		leftOut = 5,
		rightArm = 0,
		rightOut = 5,
		leftLeg = 0,
		rightLeg = 0,
		knees = 0,
		tool = 0,
	}
	local activity = state.activity
	if activity == "Walk" then
		local step = math.sin(state.walked / STRIDE * 2 * math.pi)
		pose.leftLeg, pose.rightLeg = step * 27, step * -27
		pose.leftArm, pose.rightArm = step * -30, step * 30
		pose.lift = math.abs(step) * -0.12
		pose.lean = 4
	elseif activity == "Look" then
		-- One hand on the railing, and the head goes slowly from side to side.
		pose.headSide = math.sin(seconds * 0.8) * 50
		pose.headDown = 6
		pose.leftArm, pose.leftOut = 42, -6
		pose.lean = 4 + math.sin(seconds * 1.9) * 1.2
	elseif activity == "Binoculars" then
		-- Together these bring both hands in front of his eyes.
		pose.leftArm, pose.rightArm = 141, 141
		pose.leftOut, pose.rightOut = 42, 42
		pose.headDown = 2
	elseif activity == "Crank" then
		pose.lean, pose.rightArm, pose.rightOut = reach(Watchman.gripAt(Watchman.crankAngle(state)))
		pose.leftArm, pose.leftOut = 58, 0
		-- Looks out to sea, not at his hands.
		pose.headDown = -pose.lean
		pose.headSide = math.sin(seconds * 0.5) * 20
	elseif activity == "Crouch" then
		-- Squats with his hands on his cap, and shivers a little.
		pose.lift = -1
		pose.leftLeg, pose.rightLeg, pose.knees = 90, 90, 90
		pose.lean = 14 + math.sin(seconds * 9) * 0.6
		pose.headDown = 16
		pose.leftArm, pose.rightArm = 158, 158
		pose.leftOut, pose.rightOut = 34, 34
	end
	return pose
end

return Watchman
