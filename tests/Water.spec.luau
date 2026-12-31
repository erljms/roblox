-- Tests for src/shared/Survival/Water.luau.

local Config = require("../src/shared/Config/Island")
local Beach = require("../src/shared/Config/Beach")
local Shape = require("../src/shared/Island/Shape")
local Tide = require("../src/shared/Typhoon/Tide")
local Water = require("../src/shared/Survival/Water")

return {
	["the sea is wet below its surface only"] = function()
		assert(Water.isInCalmWater(1300, -1, 0, Config.seaLevel), "dry in the sea")
		assert(not Water.isInCalmWater(1300, 1, 0, Config.seaLevel), "wet above the sea")
	end,

	["the river and the pool are wet"] = function()
		for _, point in Config.river.path do
			assert(
				Water.isInCalmWater(point.x, -1, point.z, Config.seaLevel),
				`dry at {point.x}, {point.z}`
			)
			assert(
				not Water.isInCalmWater(point.x, 1, point.z, Config.seaLevel),
				`wet above {point.x}, {point.z}`
			)
		end
	end,

	["the river is wet under the rock that sticks out over it"] = function()
		local found = 0
		for x = 250, 480, 3 do
			for z = 300, 900, 3 do
				local isUnderRock = Shape.isInGorge(x, -1, z) and Shape.heightAt(x, z) > 0
				if isUnderRock and Shape.riverFloorAt(x, z) < -1.5 then
					found += 1
					assert(Water.isInCalmWater(x, -1, z, Config.seaLevel), `dry at {x}, {z}`)
				end
			end
		end
		assert(found > 0, "no place under the river's rock")
	end,

	["the stream on the mountain is wet"] = function()
		local pond = Config.stream.path[#Config.stream.path]
		local waterY = Config.stream.waterY
		assert(Water.isInCalmWater(pond.x, waterY - 1, pond.z, Config.seaLevel), "dry in the pond")
		assert(
			not Water.isInCalmWater(pond.x, waterY + 1, pond.z, Config.seaLevel),
			"wet above the pond"
		)
	end,

	["caves and dry land are dry"] = function()
		for _, point in Config.cave.points do
			assert(
				not Water.isInCalmWater(point.x, point.floor + 1, point.z, Config.seaLevel),
				"wet cave"
			)
		end
		assert(not Water.isInCalmWater(0, 3, 700, Config.seaLevel), "wet land")
	end,

	["nobody drowns or gets cold above the sea that pulled back"] = function()
		-- Where the tester of test 13 stood: the middle of the body, and the ground there.
		for _, spot in { { x = -95, y = -4.3, z = 1184 }, { x = -103, y = -1.5, z = 1174 } } do
			local function isWet(height: number, drop: number): boolean
				local seaY = Tide.seaY(drop, spot.x, spot.z)
				return Water.isInCalmWater(spot.x, spot.y - 3 + height, spot.z, seaY)
			end
			assert(not isWet(5, Beach.sea.drop), "the head is under water")
		end
		local seaY = Tide.seaY(Beach.sea.drop, -103, 1174)
		assert(not Water.isInCalmWater(-103, -2.5, 1174, seaY), "wet on the bare sand")
		assert(Water.isInCalmWater(-103, -2.5, 1174, Config.seaLevel), "dry in the normal sea")
	end,
}
