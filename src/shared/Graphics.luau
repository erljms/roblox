--!strict
-- Whether this player sees all effects, or only a few to keep the game smooth. Client only. It is kept until they
-- leave the match, also when they respawn.

local Config = require("./Config/Graphics")
local Signal = require("./Signal")

local Graphics = {}

local isLow = false
local hasChosen = false

-- Fires with the new value.
Graphics.changed = Signal.new() :: Signal.Signal<boolean>

local function set(low: boolean)
	if low ~= isLow then
		isLow = low
		Graphics.changed:fire(low)
	end
end

function Graphics.isLow(): boolean
	return isLow
end

-- The player pressed the button.
function Graphics.choose(low: boolean)
	hasChosen = true
	set(low)
end

-- The game thinks this device needs it. What the player chose is stronger.
function Graphics.suggestLow()
	if not hasChosen then
		set(true)
	end
end

function Graphics.hasChosen(): boolean
	return hasChosen
end

-- `share` in the low mode, and everything in the normal one.
function Graphics.share(share: number): number
	return if isLow then share else 1
end

-- Whether the last measured rounds were all slow. `rates` are frames a second, oldest first.
function Graphics.isSlow(rates: { number }): boolean
	local check = Config.check
	if #rates < check.slowRounds then
		return false
	end
	for index = #rates - check.slowRounds + 1, #rates do
		if rates[index] >= check.slowFrames then
			return false
		end
	end
	return true
end

return Graphics
