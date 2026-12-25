--!strict
-- How animals in the sea find their way: from one free place to the next, and away from players. Plain math,
-- so it can be tested outside Roblox.

local Config = require("../Config/Island")
local Look = require("../Config/Scenery")
local SeaFloor = require("./SeaFloor")
local Shape = require("./Shape")

type NextRandom = () -> number
export type Swimmer = {
	x: number,
	y: number,
	z: number,
	-- In radians. At 0 it looks toward -Z.
	yaw: number,
	goalX: number,
	goalY: number,
	goalZ: number,
	-- Stays just above the sand, like a ray.
	isLow: boolean,
}

local SeaSwim = {}

local TRIES = 8
-- Close enough to a goal to pick the next one.
local ARRIVED = 9
-- Studs per second that they can go up or down.
local RISE_SPEED = 2.5
local LOW_GAP = 1.2

function SeaSwim.isFree(x: number, z: number): boolean
	return Shape.distanceInland(x, z) < -Look.swimming.offshore and SeaFloor.isOpen(x, z)
end

-- The lowest and highest an animal can be at a point.
local function limits(x: number, z: number, isLow: boolean): (number, number)
	local floor = Shape.heightAt(x, z)
	if isLow then
		return floor + LOW_GAP, floor + LOW_GAP
	end
	return floor + Look.swimming.overFloor, Config.seaLevel - Look.swimming.underSurface
end

-- Picks the next goal. With `fromX` and `fromZ` it leads away from there. Keeps the old one if nothing is free.
function SeaSwim.turn(swimmer: Swimmer, random: NextRandom, fromX: number?, fromZ: number?)
	local length = Look.swimming.legLength
	for try = 1, TRIES do
		local angle = random() * 2 * math.pi
		if fromX and fromZ then
			-- Looks further to the sides with every try, in case the way out is blocked.
			angle = math.atan2(swimmer.z - fromZ, swimmer.x - fromX)
				+ (random() - 0.5) * math.pi * try / TRIES * 1.6
		end
		local x = swimmer.x + math.cos(angle) * length
		local z = swimmer.z + math.sin(angle) * length
		if SeaSwim.isFree(x, z) and SeaSwim.isFree((swimmer.x + x) / 2, (swimmer.z + z) / 2) then
			local low, high = limits(x, z, swimmer.isLow)
			swimmer.goalX, swimmer.goalZ = x, z
			swimmer.goalY = low + (high - low) * random()
			return
		end
	end
end

-- An animal somewhere around a point, or nil if no place there is free.
function SeaSwim.new(random: NextRandom, x: number, z: number, isLow: boolean): Swimmer?
	local rule = Look.swimming
	for _ = 1, TRIES do
		local angle = random() * 2 * math.pi
		local distance = rule.nearest + (rule.farthest - rule.nearest) * random()
		local atX, atZ = x + math.cos(angle) * distance, z + math.sin(angle) * distance
		if SeaSwim.isFree(atX, atZ) then
			local low, high = limits(atX, atZ, isLow)
			local y = low + (high - low) * random()
			local swimmer = {
				x = atX,
				y = y,
				z = atZ,
				yaw = random() * 2 * math.pi,
				goalX = atX,
				goalY = y,
				goalZ = atZ,
				isLow = isLow,
			}
			SeaSwim.turn(swimmer, random)
			return swimmer
		end
	end
	return nil
end

function SeaSwim.hasArrived(swimmer: Swimmer): boolean
	return Shape.distance(swimmer.x, swimmer.z, swimmer.goalX, swimmer.goalZ) < ARRIVED
end

-- Moves toward the goal. False when something is in the way, so it needs another goal.
function SeaSwim.step(swimmer: Swimmer, delta: number, speed: number, turnSpeed: number): boolean
	local wanted = math.atan2(-(swimmer.goalX - swimmer.x), -(swimmer.goalZ - swimmer.z))
	local turn = (wanted - swimmer.yaw + math.pi) % (2 * math.pi) - math.pi
	local most = math.rad(turnSpeed) * delta
	swimmer.yaw += math.clamp(turn, -most, most)

	local x = swimmer.x - math.sin(swimmer.yaw) * speed * delta
	local z = swimmer.z - math.cos(swimmer.yaw) * speed * delta
	if not SeaSwim.isFree(x, z) then
		return false
	end
	swimmer.x, swimmer.z = x, z
	local rise = RISE_SPEED * delta
	local low, high = limits(x, z, swimmer.isLow)
	local y = swimmer.y + math.clamp(swimmer.goalY - swimmer.y, -rise, rise)
	swimmer.y = math.clamp(y, low, math.max(low, high))
	return true
end

return SeaSwim
