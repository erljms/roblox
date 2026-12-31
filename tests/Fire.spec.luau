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

	["a fire starts small, and a piece is gone after 40 to 50 seconds"] = function()
		for _, step in { 0.5, 1 } do
			local health, age = 100, 0
			while health > 0 do
				age += step
				health -= Fire.damage(100, age, step)
				assert(age ~= 10 or health > 85, "it burns too fast at first")
			end
			assert(age >= 40 and age <= 50, `gone after {age}`)
		end
	end,

	["a fire put out early never spreads"] = function()
		assert(not Fire.spreads(0) and not Fire.spreads(14.9))
		assert(Fire.spreads(15) and Fire.spreads(45))
	end,

	["a fire left alone almost surely reaches the next piece"] = function()
		local health, age, nextAt, safe = 100, 0, 0, 1
		while true do
			age += 1
			if Fire.spreads(age) and age >= nextAt then
				nextAt = age + Config.fire.spreadSeconds
				safe *= 1 - Config.fire.spreadChance
			end
			health -= Fire.damage(100, age, 1)
			if health <= 0 then
				break
			end
		end
		assert(safe < 0.15, `one neighbor is safe with a chance of {safe}`)
		assert(safe ^ 3 < 0.003, "a post with three neighbors burns alone")
	end,

	["water lands in front of the player"] = function()
		-- 6 studs ahead, and 10 around that.
		assert(Fire.isInSplash(0, 0, -15.9, 0, -1, 0))
		assert(not Fire.isInSplash(0, 0, -16.1, 0, -1, 0))
		assert(Fire.isInSplash(3.9, 0, 0, -1, 0, 0), "right behind")
		assert(not Fire.isInSplash(4.1, 0, 0, -1, 0, 0), "behind")
		assert(not Fire.isInSplash(0, 10.1, -6, 0, -1, 0), "too high")
		assert(not Fire.isInSplash(0, 0, -15, 0, -1, 1.5), "spare")
	end,
}
