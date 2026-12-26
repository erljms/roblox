--!strict

local Island = require("../src/shared/Config/Island")
local Typhoon = require("../src/shared/Config/Typhoon")

return {
	["harder rain hides more, but never everything"] = function()
		local look = Typhoon.look
		assert(#look.fogDensity == 5 and #look.rainDrops == 5)
		assert(look.fogDensity[1] > Island.fog.lowDensity, "a storm is as clear as a calm day")
		for signal = 2, 5 do
			assert(look.fogDensity[signal] > look.fogDensity[signal - 1])
			assert(look.rainDrops[signal] > look.rainDrops[signal - 1])
		end
		assert(look.fogDensity[5] <= 0.7 and look.rainDrops[5] == 1)
	end,
}
