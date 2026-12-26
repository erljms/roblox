-- Tests for src/shared/Typhoon/MudFlow.luau.

local Config = require("../src/shared/Config/Typhoon")
local MudFlow = require("../src/shared/Typhoon/MudFlow")

local RUMBLE = Config.landslides.rumbleSeconds

return {
	["mud only moves down, slowly at first"] = function()
		local last = MudFlow.front(0)
		for seconds = 0, MudFlow.SECONDS, 0.1 do
			local front = MudFlow.front(seconds)
			assert(front >= last, "it goes back up")
			assert(front - last < 0.1, "it jumps")
			last = front
		end
		assert(MudFlow.front(RUMBLE / 2) < -0.7, "it slides before the warning is over")
	end,

	["it reaches the middle soon after the rumble"] = function()
		assert(MudFlow.thickness(0, 0, RUMBLE - 2, 1) == 0, "it comes too early")
		assert(MudFlow.thickness(0, 0, RUMBLE + 2, 1) > 1, "it comes too late")
	end,

	["it is one soft mass, without steps or holes"] = function()
		for seconds = 1, MudFlow.SECONDS, 1.7 do
			for along = -1.4, 1.4, 0.05 do
				for across = -1.4, 1.4, 0.05 do
					local here = MudFlow.thickness(along, across, seconds, 3)
					local below = MudFlow.thickness(along + 0.05, across, seconds, 3)
					assert(here >= 0 and here <= Config.look.mud.thickness * 2, `{here} thick`)
					assert(math.abs(here - below) < 2, "there is a step")
				end
			end
		end
	end,

	["it doesn't change while it lies still"] = function()
		local before: number? = nil
		for seconds = 0, MudFlow.SECONDS, 0.5 do
			if MudFlow.isStill(seconds) then
				local now = MudFlow.thickness(0.2, 0.1, seconds, 4)
				assert(before == nil or math.abs(now - before) < 0.0001, "it still moves")
				before = now
			end
		end
		assert(before ~= nil, "it never lies still")
	end,

	["nothing is outside the place, before it or after it"] = function()
		for _, seconds in { 5, 12, 20 } do
			for step = -1.4, 1.4, 0.1 do
				assert(MudFlow.thickness(1, step, seconds, 5) == 0, "it goes too far down")
				assert(MudFlow.thickness(-1, step, seconds, 5) == 0, "it starts too high")
				assert(MudFlow.thickness(step, 1, seconds, 5) == 0, "it is too wide")
			end
		end
		assert(MudFlow.thickness(-0.8, 0, 0, 5) == 0, "it is there at the start")
		assert(MudFlow.thickness(0, 0, MudFlow.SECONDS, 5) == 0, "it stays")
	end,
}
