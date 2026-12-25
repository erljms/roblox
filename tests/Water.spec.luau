-- Tests for src/shared/Survival/Water.luau.

local Config = require("../src/shared/Config/Island")
local Shape = require("../src/shared/Island/Shape")
local Water = require("../src/shared/Survival/Water")

return {
	["the sea is wet below its surface only"] = function()
		assert(Water.isInCalmWater(1300, -1, 0), "dry in the sea")
		assert(not Water.isInCalmWater(1300, 1, 0), "wet above the sea")
	end,

	["the river and the pool are wet"] = function()
		for _, point in Config.river.path do
			assert(Water.isInCalmWater(point.x, -1, point.z), `dry at {point.x}, {point.z}`)
			assert(not Water.isInCalmWater(point.x, 1, point.z), `wet above {point.x}, {point.z}`)
		end
	end,

	["the river is wet under the rock that sticks out over it"] = function()
		local found = 0
		for x = 250, 480, 3 do
			for z = 300, 900, 3 do
				local isUnderRock = Shape.isInGorge(x, -1, z) and Shape.heightAt(x, z) > 0
				if isUnderRock and Shape.riverFloorAt(x, z) < -1.5 then
					found += 1
					assert(Water.isInCalmWater(x, -1, z), `dry at {x}, {z}`)
				end
			end
		end
		assert(found > 0, "no place under the river's rock")
	end,

	["the stream on the mountain is wet"] = function()
		local pond = Config.stream.path[#Config.stream.path]
		local waterY = Config.stream.waterY
		assert(Water.isInCalmWater(pond.x, waterY - 1, pond.z), "dry in the pond")
		assert(not Water.isInCalmWater(pond.x, waterY + 1, pond.z), "wet above the pond")
	end,

	["caves and dry land are dry"] = function()
		for _, point in Config.cave.points do
			assert(not Water.isInCalmWater(point.x, point.floor + 1, point.z), "wet cave")
		end
		assert(not Water.isInCalmWater(0, 3, 700), "wet land")
	end,
}
