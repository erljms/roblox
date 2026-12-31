-- Tests for the merchant's lost dog: when it goes missing, where it hides, its paw prints, and its way home.

local CampLife = require("../src/shared/Island/CampLife")
local CampPaths = require("../src/shared/Island/CampPaths")
local Config = require("../src/shared/Config/LostDog")
local Island = require("../src/shared/Config/Island")
local LostDogLife = require("../src/shared/Island/LostDogLife")
local LostDogWay = require("../src/shared/Island/LostDogWay")
local Shape = require("../src/shared/Island/Shape")
local Zones = require("../src/shared/Island/Zones")

local SEEDS = 12
local STEP = 0.05

type Hiding = { x: number, z: number, way: CampPaths.Path }
local hidings: { Hiding } = {}
for seed = 1, SEEDS do
	local spot = LostDogWay.pickSpot(seed * 104729 % 1000000, {})
	assert(spot, "there is always a place to hide")
	local way = LostDogWay.find(spot.x, spot.z)
	-- The server tries another place then.
	if way then
		table.insert(hidings, { x = spot.x, z = spot.z, way = way })
	end
end

return {
	["it goes missing once in the first floods, each as likely"] = function()
		local counts = {}
		for first = 0, 0.99, 0.01 do
			for second = 0, 0.99, 0.01 do
				local rolls = { first, second, 0.99 }
				for flood = 1, Config.floods do
					if LostDogLife.goesMissing(flood - 1, rolls[flood]) then
						counts[flood] = (counts[flood] or 0) + 1
						break
					end
				end
			end
		end
		for flood = 1, Config.floods do
			assert(math.abs(counts[flood] / 10000 - 1 / Config.floods) < 0.02, flood)
		end
		assert(LostDogLife.goesMissing(Config.floods + 2, 0.99))
	end,

	["it hides on dry ground in the hills, and nearly every place has a way"] = function()
		assert(#hidings >= SEEDS - 2, `only {#hidings} of {SEEDS}`)
		for _, hiding in hidings do
			local x, z = hiding.x, hiding.z
			assert(Zones.areaAt(x, z) == "Hills")
			assert(Shape.slopeAt(x, z) <= Config.steepest)
		end
	end,

	["it doesn't hide in the same corner every time"] = function()
		local west, east = math.huge, -math.huge
		for _, hiding in hidings do
			west, east = math.min(west, hiding.x), math.max(east, hiding.x)
		end
		assert(east - west > 100)
	end,

	["its way goes from the camp to the dog, not through water"] = function()
		for _, hiding in hidings do
			local way = hiding.way
			local endX, endZ = LostDogWay.toIsland(way[#way])
			assert(math.abs(endX - hiding.x) < 0.01 and math.abs(endZ - hiding.z) < 0.01)
			assert(CampPaths.distance(way[1], LostDogWay.START) < 0.01)
			for walked = 0, CampPaths.length(way), 2 do
				local x, z = LostDogWay.toIsland((CampPaths.along(way, walked)))
				local height = Shape.heightAt(x, z)
				assert(height > Shape.waterLevelAt(x, z, height), `wet at {x}, {z}`)
				local far = Shape.distance(x, z, Island.shop.x, Island.shop.z)
				assert(far > 20, `through the camp at {x}, {z}`)
			end
		end
	end,

	["paw prints begin at the camp and stop before the dog"] = function()
		for _, hiding in hidings do
			local prints = LostDogLife.prints(hiding.way)
			assert(CampPaths.distance(prints[1].at, hiding.way[1]) < 4)
			local last = CampPaths.distance(prints[#prints].at, hiding.way[#hiding.way])
			assert(last > 15 and last <= Config.prints.endBefore + 2, last)
			for index = 2, #prints do
				assert(CampPaths.distance(prints[index].at, prints[index - 1].at) < 3.5)
			end
		end
	end,

	["found, it runs home without a jump and joins the camp"] = function()
		for index, hiding in hidings do
			local dayTime = index * 17
			local home = LostDogLife.homecoming(hiding.way, dayTime)
			assert(home.seconds < 120, home.seconds)
			local before = LostDogLife.running(home, 0).at
			for seconds = 0, home.seconds, STEP do
				local at = LostDogLife.running(home, seconds).at
				local moved = CampPaths.distance(at, before)
				assert(moved < Config.homeSpeed * STEP + 0.01, `jumps {moved} at {seconds}`)
				before = at
			end
			local camp = CampLife.day(dayTime + home.seconds).smallDog
			assert(CampPaths.distance(before, camp.at) < 0.1)
		end
	end,

	["it is missing, found and home at the right times"] = function()
		local status = LostDogLife.status
		assert(status(nil, nil, 0, nil, 50) == "Home")
		assert(status(100, nil, 0, nil, 50) == "Away")
		assert(status(100, nil, 0, nil, 150) == "Missing")
		assert(status(100, 160, 30, nil, 170) == "Running")
		assert(status(100, 160, 30, nil, 190) == "Home")
	end,

	["at the siren it leaves with the others only if it was home"] = function()
		local status = LostDogLife.status
		assert(status(100, nil, 0, 200, 210) == "Away")
		assert(status(100, 160, 30, 200, 210) == "Home")
		assert(status(100, 180, 30, 200, 230) == "Away")
	end,

	["it barks often while it waits"] = function()
		local barks = 0
		for seconds = 0, 60, 0.5 do
			if LostDogLife.missing(hidings[1].way, seconds).activity == "Bark" then
				barks += 1
			end
		end
		assert(barks > 40)
	end,
}
