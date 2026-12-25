--!strict
-- Random numbers that are always the same for the same seed. Roblox's Random doesn't exist in the test
-- runner, so this is a small one of our own.

export type NextRandom = () -> number

local NumberStream = {}

-- Returns a function that gives numbers from 0 up to 1.
function NumberStream.new(seed: number): NextRandom
	local state = seed % 2147483646 + 1
	return function()
		state = state * 48271 % 2147483647
		return (state - 1) / 2147483646
	end
end

return NumberStream
