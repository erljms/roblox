-- Tests for src/shared/Classes/Speed.luau: who moves faster, and where.

local Speed = require("../src/shared/Classes/Speed")

local BOTH: Speed.Bonuses = { swim = 1.2, climb = 1.2 }

-- How much height a slope of this many degrees gives for one stud forward.
local function rise(degrees: number): number
	return math.tan(math.rad(degrees))
end

return {
	["the swimming bonus only counts in the water"] = function()
		assert(Speed.factor({ state = "Swimming", rise = 0 }, { swim = 1.2, climb = 1 }) == 1.2)
		assert(Speed.factor({ state = "Walking", rise = 0 }, { swim = 1.2, climb = 1 }) == 1)
	end,

	["the climbing bonus only counts uphill"] = function()
		local function on(degrees: number): number
			return Speed.factor({ state = "Walking", rise = rise(degrees) }, BOTH)
		end
		assert(on(0) == 1 and on(9) == 1, "faster on flat ground")
		assert(on(11) == 1.2 and on(40) == 1.2, "not faster uphill")
		assert(on(-30) == 1, "faster downhill")
	end,

	["the climbing bonus counts on ladders"] = function()
		assert(Speed.factor({ state = "Climbing", rise = 0 }, { swim = 1, climb = 1.2 }) == 1.2)
		assert(Speed.factor({ state = "Climbing", rise = 0 }, { swim = 1.2, climb = 1 }) == 1)
	end,

	["the two never add up"] = function()
		assert(Speed.factor({ state = "Swimming", rise = rise(40) }, BOTH) == 1.2)
	end,

	["the rise comes from the ground and the way someone walks"] = function()
		-- Ground that goes up 45 degrees toward +x leans back toward -x.
		local lean = math.sqrt(0.5)
		assert(math.abs(Speed.rise(-lean, lean, 0, 1, 0) - 1) < 1e-9, "straight up")
		assert(math.abs(Speed.rise(-lean, lean, 0, -1, 0) + 1) < 1e-9, "straight down")
		assert(math.abs(Speed.rise(-lean, lean, 0, 0, 1)) < 1e-9, "along the slope")
		assert(Speed.rise(0, 1, 0, 1, 0) == 0, "flat ground")
		assert(Speed.rise(1, 0, 0, 1, 0) == 0, "a wall")
		assert(math.abs(Speed.rise(-lean, lean, 0, 0.5, 0) - 1) < 1e-9, "walking slowly")
		assert(Speed.rise(-lean, lean, 0, 0, 0) == 0, "standing still")
	end,
}
