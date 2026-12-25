-- Tests for src/shared/Survival/Collapse.luau.

local Collapse = require("../src/shared/Survival/Collapse")

-- 12 studs wide and 1 deep, 20 studs up.
local WALL = { x = 100, y = 20, z = 50, halfX = 6, halfZ = 0.5 }

return {
	["it hits someone below it"] = function()
		assert(Collapse.isUnder(WALL, 100, 10, 50), "missed below")
		assert(Collapse.isUnder(WALL, 105, 18, 50), "missed right below")
	end,

	["it misses someone beside, above or far below it"] = function()
		assert(not Collapse.isUnder(WALL, 110, 10, 50), "hit beside")
		assert(not Collapse.isUnder(WALL, 100, 10, 54), "hit in front")
		assert(not Collapse.isUnder(WALL, 100, 23.5, 50), "hit someone standing on it")
		assert(not Collapse.isUnder(WALL, 100, 7, 50), "hit far below")
	end,
}
