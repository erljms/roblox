--!strict
local Config = require("../src/shared/Config/Life")
local Island = require("../src/shared/Config/Island")
local LifeRules = require("../src/shared/Island/LifeRules")
local LifeShapes = require("../src/shared/Island/LifeShapes")
local RiverFlow = require("../src/shared/Island/RiverFlow")
local Shape = require("../src/shared/Island/Shape")
local Cave = require("../src/shared/Island/Cave")

local function near(a: number, b: number, most: number, what: string)
	assert(math.abs(a - b) <= most, `{what}: {a} instead of {b}`)
end

return {
	["animals are light and have no balls"] = function()
		for name, model in LifeShapes do
			assert(#model >= 2 and #model <= 30, `{name} has {#model} pieces`)
			for _, piece in model do
				assert(piece.shape ~= "Ball", `{name} has a ball`)
				assert(math.min(piece.size[1], piece.size[2], piece.size[3]) >= 0.05, name)
			end
		end
	end,

	["birds and fireflies stay on dry grass"] = function()
		local pool = Island.river.path[1]
		assert(not LifeRules.isMeadow(pool.x, pool.z), "in the pool")
		assert(not LifeRules.isMeadow(Island.coast.radius + 100, 0), "in the sea")
		assert(LifeRules.isMeadow(-100, 700), "not in the meadow")
	end,

	["crabs live on the dry sand, all around the island"] = function()
		local found = 0
		for step = 0, 71 do
			local angle = step / 36 * math.pi
			for inland = 6, 30, 6 do
				local x, z = LifeRules.shoreAt(angle, inland)
				if LifeRules.isBeach(x, z) then
					found += 1
					assert(Shape.heightAt(x, z) > Island.seaLevel, "under water")
				end
			end
			local x, z = LifeRules.shoreAt(angle, -10)
			assert(not LifeRules.isBeach(x, z), "in the sea")
		end
		assert(found > 72, `only {found} places`)
	end,

	["the shore is where the sea starts"] = function()
		for step = 0, 71 do
			local x, z = LifeRules.shoreAt(step / 36 * math.pi, 0)
			near(Shape.distanceInland(x, z), 0, 1, "inland")
		end
	end,

	["waves roll in without jumps, and are invisible at both ends"] = function()
		local rule = Config.waves
		local before = LifeRules.wave(0)
		near(before, rule.from, 0.01, "start")
		for step = 1, 200 do
			local inland, transparency = LifeRules.wave(step / 200)
			assert(math.abs(inland - before) < 0.4, `jumps at {step / 200}`)
			assert(inland <= rule.to and transparency >= 0 and transparency <= 1, "limits")
			before = inland
		end
		local _, first = LifeRules.wave(0)
		local _, last = LifeRules.wave(1)
		assert(first == 1 and last == 1, "visible at an end")
	end,

	["a wave lands once"] = function()
		local lands = 0
		for step = 1, 100 do
			if LifeRules.landed((step - 1) / 100, step / 100) then
				lands += 1
			end
		end
		assert(lands == 1 and not LifeRules.landed(0.99, 0.01), "landed")
	end,

	["no waves in the mouth of the river"] = function()
		local mouth = Island.river.path[#Island.river.path]
		assert(not LifeRules.hasWaves(mouth.x, mouth.z), "waves")
	end,

	["a jump starts and ends at the water, first up and then down"] = function()
		local rule = Config.jumpers
		local first, up = LifeRules.jump(0)
		local top, flat = LifeRules.jump(0.5)
		local last, down = LifeRules.jump(1)
		near(first, 0, 0.001, "start")
		near(top, rule.height, 0.001, "top")
		near(last, 0, 0.001, "end")
		assert(up > 30 and math.abs(flat) < 0.1 and down < -30, "turn")
	end,

	["fish jump in the river and the sea, not on land or under the waterfall"] = function()
		local path = RiverFlow.river
		local places = 0
		for along = 0, RiverFlow.length(path), 10 do
			local x, z = RiverFlow.pointAt(path, along, 0)
			if LifeRules.canJump(x, z) then
				places += 1
			end
		end
		assert(places > 20, `only {places} places in the river`)
		assert(not LifeRules.canJump(path[1].x, path[1].z), "under the waterfall")
		assert(not LifeRules.canJump(-100, 700), "on land")
		assert(LifeRules.canJump(Island.coast.radius + 150, 0), "not in the sea")
	end,

	["dragonflies fly over the river, and only near it"] = function()
		local rule = Config.dragonflies
		local path = RiverFlow.river
		local random = { 0, 0.25, 0.5, 0.75, 1 }
		for along = 60, RiverFlow.length(path) - 60, 50 do
			local x, z = RiverFlow.pointAt(path, along, 10)
			for _, a in random do
				for _, b in random do
					local atX, atY, atZ = LifeRules.overRiver(x, z, a, b, b)
					assert(atX, "no place")
					assert(Shape.distanceToRiver(atX, atZ) <= rule.side + 0.1, "beside the river")
					assert(atY >= Island.seaLevel + rule.height[1], "in the water")
				end
			end
		end
		assert(LifeRules.overRiver(-600, 0, 0, 0, 0) == nil, "far from the river")
	end,

	["bats have both rooms of the cave, and don't fly into the rock"] = function()
		local rooms = LifeRules.rooms()
		assert(#rooms == 2, `{#rooms} rooms`)
		local rule = Config.bats
		for _, room in rooms do
			for step = 0, 23 do
				local angle = step / 12 * math.pi
				for _, up in { -2.5, 2.5 } do
					local x = room.x + math.cos(angle) * rule.circle
					local z = room.z + math.sin(angle) * rule.circle
					assert(Cave.contains(x, room.floor + rule.height + up, z), "in the rock")
				end
			end
		end
	end,

	["fireflies are dark for a part of the time"] = function()
		local dark, bright = 0, 0
		for step = 0, 99 do
			local light = LifeRules.blink(step / 100 * Config.fireflies.blinkSeconds, 0.3)
			assert(light >= 0 and light <= 1, "limits")
			dark += if light == 0 then 1 else 0
			bright += if light > 0.9 then 1 else 0
		end
		assert(dark > 20 and bright > 20, `{dark} dark and {bright} bright`)
	end,
}
