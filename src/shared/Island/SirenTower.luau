--!strict
-- The rules of the siren tower: where it stands, what it keeps away, and how its siren sounds and its light
-- blinks. SirenTowerShape and SirenFence say how it looks, and Watchman what the man on top does.

local Config = require("../Config/Island")
local Shape = require("./Shape")

-- `y` is the ground at the middle of the tower, the highest point of the island.
export type Place = { x: number, y: number, z: number }
-- Measured from that place.
export type Block = { size: { number }, y: number }

local SirenTower = {}

local rule = Config.sirenTower
-- The block sticks out of the fence, so nobody touches the wire, and reaches under the lowest ground there.
local BLOCK_MARGIN = 0.8
local BLOCK_DEPTH = 14
-- The tone never stops completely while it still sounds, because a sound can't play at speed 0.
local SLOWEST = 0.35

local saved: Place? = nil

function SirenTower.place(): Place
	if saved then
		return saved
	end
	local x, z = Config.mountain.x, Config.mountain.z
	local place = { x = x, y = Shape.heightAt(x, z), z = z }
	saved = place
	return place
end

-- True where nobody may build.
function SirenTower.isNear(x: number, z: number): boolean
	return Shape.distance(x, z, Config.mountain.x, Config.mountain.z) < rule.noBuildRadius
end

-- True inside the fence and right next to it, where nothing may grow.
function SirenTower.isFenced(x: number, z: number): boolean
	local reach = rule.fenceDistance + rule.clearOfFence
	return math.abs(x - Config.mountain.x) < reach and math.abs(z - Config.mountain.z) < reach
end

-- The invisible block that keeps players out. It is solid all the way through, so there is no inside to get
-- stuck in, and so high that nobody ever stands on it.
function SirenTower.block(): Block
	local wide = 2 * (rule.fenceDistance + BLOCK_MARGIN)
	local high = rule.blockHeight + BLOCK_DEPTH
	return { size = { wide, high, wide }, y = high / 2 - BLOCK_DEPTH }
end

-- How much of the siren is left at a distance, from 1 to 0. The same as a Roblox sound with Linear roll-off.
function SirenTower.loudness(distance: number): number
	local share = (distance - rule.fullDistance) / (rule.silentDistance - rule.fullDistance)
	return 1 - math.clamp(share, 0, 1)
end

-- How far the siren has got going, from 0 to 1, a moment later.
function SirenTower.nextLevel(level: number, isSounding: boolean, seconds: number): number
	local step = seconds / rule.windSeconds
	return math.clamp(level + (if isSounding then step else -step), 0, 1)
end

-- The playback speed and the volume. `seconds` is the server's time, so everyone hears the same rise and fall.
function SirenTower.sound(level: number, seconds: number): (number, number)
	local share = 0.5 - 0.5 * math.cos(seconds / rule.waveSeconds * 2 * math.pi)
	local speed = rule.lowSpeed + (rule.highSpeed - rule.lowSpeed) * share
	return speed * (SLOWEST + (1 - SLOWEST) * level), rule.sirenVolume * level
end

-- `state` is a Messages.State. On a calm day the light just burns.
function SirenTower.isLightOn(state: string, seconds: number): boolean
	local blink = if state == "Siren"
		then rule.sirenBlink
		elseif state == "Typhoon" or state == "Eye" then rule.stormBlink
		else nil
	return blink == nil or seconds % (2 * blink) < blink
end

return SirenTower
