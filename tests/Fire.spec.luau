-- Tests for src/shared/Typhoon/Fire.luau.

local Config = require("../src/shared/Config/Typhoon")
local Fire = require("../src/shared/Typhoon/Fire")

return {
	["a house has about a 30% chance of fire in a whole drought"] = function()
		for _, drought in Config.droughts do
			local days = drought.lastDay - drought.firstDay + 1
			local seconds = days * Config.calmDaySeconds
			assert(seconds == 240, `it takes {seconds} seconds`)
			-- The drought is over at the moment of the last one, so that one doesn't count.
			local rolls = math.ceil(seconds / Config.fire.rollSeconds) - 1
			local safe = 1
			for roll = 1, rolls do
				safe *= 1 - Fire.chance(roll)
			end
			assert(math.abs(1 - safe - 0.3) < 0.03, `the chance is {1 - safe}`)
		end
	end,

	["only dry kogon and kahoy burn"] = function()
		assert(Fire.canBurn("Kogon", false) and Fire.canBurn("Kahoy", false), "it doesn't burn")
		assert(Fire.canBurn("KahoyPako", false), "pako stops fire")
		assert(not Fire.canBurn("Kogon", true), "wet kogon burns")
		for _, material in { "Bato", "Yero", "Baul" } do
			assert(not Fire.canBurn(material, false), `{material} burns`)
		end
	end,

	["a burning piece is gone after about 33 seconds"] = function()
		assert(Fire.damage(100, 33) < 100 and Fire.damage(100, 34) > 100, "wrong speed")
	end,
}
