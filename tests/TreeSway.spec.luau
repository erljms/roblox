--!strict

local Config = require("../src/shared/Config/Scenery")
local TreeSway = require("../src/shared/Island/TreeSway")
local Typhoon = require("../src/shared/Config/Typhoon")

return {
	["trees stand still on a calm day, also in its gusts"] = function()
		local calm = Config.wind.calm
		local gust = math.sqrt(calm.x ^ 2 + calm.z ^ 2) * Config.wind.gust
		assert(TreeSway.force(gust) == 0, "they move without a storm")
		assert(TreeSway.lean(0, 12, 300, -40) == 0, "they lean without wind")
	end,

	["trees move more in stronger wind, and never past the limit"] = function()
		local look = Typhoon.look
		local last = 0
		for strength = 1, 5 do
			local force = TreeSway.force(look.windTyphoon + look.windPerStrength * strength)
			assert(force > last, `not more at strength {strength}`)
			last = force
		end
		assert(last < 1, "no room for gusts")
		for beat = 0, 60, 0.1 do
			local lean = math.deg(TreeSway.lean(1, beat, beat * 7, -beat * 3))
			assert(math.abs(lean) <= Config.treeSway.angle * 1.01, `leans {lean} degrees`)
			assert(lean > -0.5 * Config.treeSway.angle, "leans far against the wind")
		end
	end,
}
