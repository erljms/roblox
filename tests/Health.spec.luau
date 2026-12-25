-- Tests for src/shared/Building/Health.luau.

local Health = require("../src/shared/Building/Health")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 0.0001
end

return {
	["wet kahoy and kogon are 25% weaker, bato and yero aren't"] = function()
		assert(Health.max("Kahoy", false) == 100 and Health.max("Kahoy", true) == 75)
		assert(Health.max("KahoyPako", true) == 150 and Health.max("Kogon", true) == 30)
		assert(Health.max("Bato", true) == 400 and Health.max("Yero", true) == 150)
		assert(Health.max("Baul", true) == 300)
	end,

	["getting wet and dry again loses nothing"] = function()
		local share = Health.damage(1, 15, "Kahoy", true)
		assert(near(share, 0.8), `{share}`)
		assert(near(share * Health.max("Kahoy", false), 80))
	end,

	["damage stops at 0"] = function()
		assert(Health.damage(0.1, 500, "Kahoy", false) == 0)
	end,

	["damage that isn't a positive number does nothing"] = function()
		for _, amount in { -5, 0, 0 / 0 } do
			assert(Health.damage(0.5, amount, "Kahoy", false) == 0.5, `{amount}`)
		end
	end,

	["one repair hit gives back 20%, up to full"] = function()
		assert(near(Health.repair(0.5), 0.7) and Health.repair(0.9) == 1)
	end,
}
