--!strict
-- How big our panels are, and how they stay clear of Roblox's jump button and our bars on a small screen.

local PhoneLayout = {}

-- Screens are laid out for this height and shrink or grow with the real one.
local DESIGN_HEIGHT = 720
-- Smaller than this and buttons get hard to tap.
local MIN_SCALE = 0.75
local MAX_SCALE = 1.25

-- From the bottom of the screen to the top of the bars with health and hunger, with a gap.
PhoneLayout.BARS = 42

-- Roblox draws a small jump button when the shorter side of the screen is at most this.
local SMALL_SCREEN = 500
-- From the bottom of the screen to the top of the jump button.
local SMALL_JUMP, BIG_JUMP = 90, 210
local GAP = 4
local SHORTEST_LIST = 60
local SMALLEST_FIT = 0.6

function PhoneLayout.scale(height: number): number
	return math.clamp(height / DESIGN_HEIGHT, MIN_SCALE, MAX_SCALE)
end

-- How far from the bottom of the screen something above the jump button has to end.
function PhoneLayout.aboveJump(width: number, height: number): number
	local isSmall = math.min(width, height) <= SMALL_SCREEN
	return (if isSmall then SMALL_JUMP else BIG_JUMP) + GAP
end

-- How high the list in a panel can be. `room` is in pixels. `others` is everything else in the panel and, like
-- `wanted` and the result, from before scaling.
function PhoneLayout.listHeight(room: number, scale: number, others: number, wanted: number): number
	local left = math.floor((room - PhoneLayout.BARS) / scale - others)
	return math.clamp(left, SHORTEST_LIST, wanted)
end

-- How much room a row of buttons takes before it shrinks. `margin` is at both ends.
function PhoneLayout.rowWidth(widths: { number }, gap: number, margin: number): number
	if #widths == 0 then
		return 0
	end
	local total = 2 * margin + (#widths - 1) * gap
	for _, width in widths do
		total += width
	end
	return total
end

-- How much a row of buttons shrinks when it needs more pixels than there are.
function PhoneLayout.fit(needed: number, room: number): number
	if needed <= 0 or room <= 0 then
		return 1
	end
	return math.clamp(room / needed, SMALLEST_FIT, 1)
end

return PhoneLayout
