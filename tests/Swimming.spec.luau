--!strict
-- Tests for water that people can swim in but not jump out of.

local Config = require("../src/shared/Config/Typhoon")
local Survival = require("../src/shared/Config/Survival")
local Swimming = require("../src/shared/Typhoon/Swimming")

local rule = Config.swimming

return {
	["people only swim in deep water"] = function()
		assert(Swimming.onlySwims(-1, 0, -20, true))
		assert(Swimming.onlySwims(-1, 0, nil, true), "no floor in reach is deep")
		assert(Swimming.onlySwims(-1, 0, -20, false), "falling in counts too")
		assert(Swimming.onlySwims(-30, nil, -32, true), "far under the surface")
	end,

	["people still jump on land and in low water"] = function()
		assert(not Swimming.onlySwims(3, nil, 0, false), "on land")
		assert(not Swimming.onlySwims(2, 1, -1, false), "in water to the knees")
		assert(not Swimming.onlySwims(5, 0, 2, false), "on a floor above the water")
		assert(not Swimming.onlySwims(4, 0, -20, false), "leaping over the water")
	end,

	["swimming up stops at the surface with the head out"] = function()
		for _, frame in { 1 / 30, 1 / 60, 1 / 165 } do
			local y, highest = -20, -20
			for _ = 1, 10 / frame do
				-- The 31 studs per second that holding jump was measured to reach.
				y += math.min(31, Swimming.mostRise(y, 0)) * frame
				highest = math.max(highest, y)
			end
			assert(highest <= 0, `rises to {highest}`)
			assert(y + Survival.headHeight - Survival.feetBelowMiddle > 1, "can't breathe")
		end
		assert(Swimming.mostRise(2, 0) < 0, "stays in the air")
	end,

	["land and floors near the surface are a way out"] = function()
		assert(Swimming.isLedge(0, 0) and Swimming.isLedge(4, 0) and Swimming.isLedge(-1, 0))
		assert(not Swimming.isLedge(-rule.depth, 0), "the ground under deep water")
		assert(not Swimming.isLedge(12, 0), "a roof far above")
	end,
}
