--!strict

local Bolt = require("../src/shared/Typhoon/Bolt")
local NumberStream = require("../src/shared/Island/NumberStream")

return {
	["a bolt reaches the ground, and never goes below it"] = function()
		for seed = 1, 50 do
			local bottom = { x = 100, y = 6, z = -40 }
			local lines = Bolt.lines(bottom, 190, NumberStream.new(seed))
			assert(#lines == Bolt.LINES, "another number of lines than the parts made for it")
			local touches = 0
			for _, line in lines do
				assert(line.to.y < line.from.y, "goes up")
				assert(line.to.y >= bottom.y - 1e-6 and line.width > 0, "below the ground")
				local dx, dz = line.to.x - bottom.x, line.to.z - bottom.z
				assert(math.sqrt(dx * dx + dz * dz) < 150, "far off")
				if math.abs(line.to.y - bottom.y) < 1e-6 and dx == 0 and dz == 0 then
					touches += 1
				end
			end
			assert(touches == 1, "doesn't end at the ground")
		end
	end,
}
