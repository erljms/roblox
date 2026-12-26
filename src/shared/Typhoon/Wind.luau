--!strict
-- How strong the wind is, and what it does to a piece of a house.

local Config = require("../Config/Typhoon")
local Calendar = require("./Calendar")

export type Piece = {
	kind: string,
	material: string,
	storey: number,
	-- From Wind.luck. The same for the whole life of a piece.
	luck: number,
	-- Whether the side that the wind reaches faces it.
	facesWind: boolean,
	isBraced: boolean,
}

local Wind = {}

local rule = Config.wind

-- Whether a typhoon is in its calm middle.
function Wind.isEye(typhoon: Calendar.Typhoon, seconds: number): boolean
	if typhoon.signal ~= Config.eye.signal then
		return false
	end
	local middle = (typhoon.startsAt + typhoon.endsAt) / 2
	return math.abs(seconds - middle) < Config.eye.seconds / 2
end

-- After the eye the wind comes from the other side.
function Wind.isTurned(typhoon: Calendar.Typhoon, seconds: number): boolean
	return typhoon.signal == Config.eye.signal
		and seconds >= (typhoon.startsAt + typhoon.endsAt) / 2
end

-- The slowest and fastest wind of a signal, for messages.
function Wind.kph(signal: number): (number, number)
	local range = rule.kph[signal]
	return range[1], range[2]
end

-- 0 to 5.
function Wind.strength(signal: number, area: string): number
	return math.clamp(signal + rule.areas[area], 0, rule.strongest)
end

-- Reads a list for strengths 1 to 5 at a strength in between. Strength 0 is 0.
local function read(list: { number }, strength: number): number
	local clamped = math.clamp(strength, 0, #list)
	local below = math.floor(clamped)
	local from = if below == 0 then 0 else list[below]
	local to = list[math.min(below + 1, #list)]
	return from + (to - from) * (clamped - below)
end

-- How much faster or slower someone walks, as a share of their speed. `along` is 1 when they walk where the wind
-- blows to, -1 when they walk into it, and in between for other directions.
function Wind.speedChange(strength: number, along: number): number
	local side = along * rule.boostSide
	return if side > 0 then read(rule.boost, strength) * side else read(rule.slow, strength) * side
end

-- The chance that someone who walks stumbles, each second.
function Wind.stumbleChance(strength: number, along: number): number
	local other = rule.stumble.otherSides
	local side = math.max(along * rule.boostSide, 0)
	return read(rule.stumble.perSecond, strength) * (other + (1 - other) * side)
end

-- `share` is a random number from 0 to 1.
function Wind.luck(share: number): number
	return rule.luck[1] + (rule.luck[2] - rule.luck[1]) * share
end

-- Damage per second to a piece that the wind reaches.
function Wind.damage(piece: Piece, strength: number): number
	local material = Config.materials[piece.material]
	return read(material.perSecond, strength)
		* rule.kinds[piece.kind]
		* (if piece.facesWind then 1 else rule.otherSides)
		* (if piece.isBraced then rule.braced else 1)
		* (1 + rule.perStorey * math.max(piece.storey - 1, 0))
		* piece.luck
end

return Wind
