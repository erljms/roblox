--!strict
-- How fast a player gathers something, and how much they get.

local Config = require("../Config/Resources")
local Shape = require("../Island/Shape")

export type Swing = {
	seconds: number,
	-- The tool in the hand, or nil for bare hands.
	tool: string?,
}
export type SwingTimer = {
	-- True when enough time went by since the last piece. Then the next one takes `seconds`.
	swing: (self: SwingTimer, userId: number, now: number, seconds: number) -> boolean,
	forget: (self: SwingTimer, userId: number) -> (),
}

local Gathering = {}

-- A swing may arrive this much early, because messages don't travel at an even speed. The next one then
-- has to wait longer, so nobody gets faster from it.
local EARLY = 0.25
-- Up to 60 degrees to each side, and always what the player stands on.
local IN_FRONT = 0.5
local STANDING_ON = 1.5

-- Uses the best tool in the bag. Nil when nothing in it works.
function Gathering.swingFor(kind: string, count: (item: string) -> number): Swing?
	local rule = Config.spots[kind]
	for _, tool in rule.tools or {} do
		if count(tool.item) > 0 then
			return { seconds = tool.seconds, tool = tool.item }
		end
	end
	local handSeconds = rule.handSeconds
	return if handSeconds then { seconds = handSeconds } else nil
end

-- The name of the swing in the config.
function Gathering.styleFor(kind: string, tool: string?): string
	if tool == nil then
		return "Pick"
	end
	return if kind == "Kahoy" then "Chop" else "Mine"
end

-- What goes in the bag. Every kind of fish is an item of its own.
function Gathering.itemFor(kind: string, look: string): string
	return if kind == "Fish" then look else kind
end

-- With a bonus of 1.2, every fifth piece comes with an extra one. `saved` is the part of a piece still owed.
function Gathering.withBonus(saved: number, bonus: number): (number, number)
	-- The tiny extra makes five times 0.2 count as 1.
	local total = saved + bonus + 1e-6
	local whole = math.floor(total)
	return whole, math.max(total - whole - 1e-6, 0)
end

-- Close enough to the river to fill a balde.
function Gathering.isAtRiver(x: number, y: number, z: number): boolean
	local river = Config.river
	-- The surface of the water is at height 0.
	return math.abs(y) <= river.height
		and Shape.distanceToRiver(x, z) <= river.reach
		and Shape.distanceInland(x, z) > 0
end

-- True when something x and z studs away is in front of a player who looks along lookX and lookZ.
function Gathering.isFacing(x: number, z: number, lookX: number, lookZ: number): boolean
	local away = math.sqrt(x * x + z * z)
	local look = math.sqrt(lookX * lookX + lookZ * lookZ)
	return away < STANDING_ON or x * lookX + z * lookZ >= away * look * IN_FRONT
end

function Gathering.newTimer(): SwingTimer
	-- User id -> when the piece they are working on is done.
	local ready: { [number]: number } = {}
	return {
		swing = function(_self, userId, now, seconds)
			local readyAt = ready[userId] or 0
			if now < readyAt - EARLY then
				return false
			end
			ready[userId] = math.max(readyAt, now) + seconds
			return true
		end,

		forget = function(_self, userId)
			ready[userId] = nil
		end,
	}
end

return Gathering
