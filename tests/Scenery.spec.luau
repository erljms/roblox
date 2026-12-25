-- Tests for the island's plants in src/shared/Island/Scenery and Plants.

local Carnation = require("../src/shared/Island/Carnation")
local Config = require("../src/shared/Config/Island")
local Look = require("../src/shared/Config/Scenery")
local PieceTurns = require("../src/shared/Island/PieceTurns")
local Plants = require("../src/shared/Island/Plants")
local ResourceSpots = require("../src/shared/Island/ResourceSpots")
local RiverFlow = require("../src/shared/Island/RiverFlow")
local Scenery = require("../src/shared/Island/Scenery")
local Shape = require("../src/shared/Island/Shape")
local Shipwreck = require("../src/shared/Island/Shipwreck")
local Spawns = require("../src/shared/Island/Spawns")
local Surface = require("../src/shared/Island/Surface")
local TreePlants = require("../src/shared/Island/TreePlants")
local WreckShape = require("../src/shared/Island/WreckShape")
local Zones = require("../src/shared/Island/Zones")

local REACH = math.ceil((Config.coast.radius + 40) / Look.plants.cellSize)

local FLOWERS = {
	Daisies = true,
	Everlasting = true,
	Milflores = true,
	Buttercups = true,
	Gumamela = true,
}

local function forEachPlant(visit: (plant: Scenery.Plant) -> ())
	for cellX = -REACH, REACH do
		for cellZ = -REACH, REACH do
			for _, plant in Scenery.plantsIn(cellX, cellZ) do
				visit(plant)
			end
		end
	end
end

return {
	["a square always gets the same plants"] = function()
		local first, second = Scenery.plantsIn(-14, 2), Scenery.plantsIn(-14, 2)
		assert(#first > 0 and #first == #second, `{#first} and {#second} plants`)
		for index, plant in first do
			local other = second[index]
			assert(plant.x == other.x and plant.kind == other.kind, `plant {index} changed`)
		end
	end,

	["every kind of plant grows somewhere, and has a model"] = function()
		local counts: { [string]: number } = {}
		forEachPlant(function(plant)
			counts[plant.kind] = (counts[plant.kind] or 0) + 1
		end)
		for kind in counts do
			assert(Plants.scenery[kind], `{kind} has no model`)
		end
		for kind in Plants.scenery do
			assert((counts[kind] or 0) >= 50, `only {counts[kind]} {kind}`)
		end
	end,

	["plants stay off water, landslide soil, the store and the strawberry field"] = function()
		local field, shop = Config.strawberryField, Config.shop
		forEachPlant(function(plant)
			if plant.floats then
				return
			end
			local x, z = plant.x, plant.z
			local where = `{plant.kind} at {x}, {z}`
			assert(plant.y > Shape.waterLevelAt(x, z, plant.y), `{where} is under water`)
			local soil = Surface.materialAt(x, z, plant.y, Shape.slopeAt(x, z))
			assert(
				soil ~= "Mud" and (soil ~= "Ground" or plant.kind == "Pebbles"),
				`{where} is on {soil}`
			)
			assert(
				Shape.distance(x, z, field.x, field.z) >= field.radius,
				`{where} is in the field`
			)
			assert(
				Shape.distance(x, z, shop.x, shop.z) >= Look.plants.clearOfShop,
				`{where} is in the store`
			)
		end)
	end,

	["rocks and foam stand only in the river"] = function()
		forEachPlant(function(plant)
			if plant.floats then
				local toRiver = Shape.distanceToRiver(plant.x, plant.z)
				assert(toRiver < Config.river.wallDistance, `{plant.kind} is {toRiver} away`)
				assert(Shape.heightAt(plant.x, plant.z) < 0.5, `{plant.kind} is on dry ground`)
			end
		end)
	end,

	["there are never too many plants on a screen"] = function()
		local amounts: { [number]: { [number]: number } } = {}
		for cellX = -REACH, REACH do
			amounts[cellX] = {}
			for cellZ = -REACH, REACH do
				amounts[cellX][cellZ] = #Scenery.plantsIn(cellX, cellZ)
			end
		end
		-- The most plants around any square.
		local function most(distance: number): number
			local cells = math.ceil(distance / Look.plants.cellSize)
			local fullest = 0
			for middleX = -REACH, REACH do
				for middleZ = -REACH, REACH do
					local total = 0
					for x = math.max(middleX - cells, -REACH), math.min(middleX + cells, REACH) do
						for z = math.max(middleZ - cells, -REACH), math.min(middleZ + cells, REACH) do
							if (x - middleX) ^ 2 + (z - middleZ) ^ 2 <= cells * cells then
								total += amounts[x][z]
							end
						end
					end
					fullest = math.max(fullest, total)
				end
			end
			return fullest
		end
		local computer, phone = most(Look.plants.distance), most(Look.plants.phoneDistance)
		assert(computer < 2500, `{computer} on a computer`)
		assert(phone < 1200, `{phone} on a phone`)
	end,

	["most of the island has grass that moves"] = function()
		local moving, all = 0, 0
		forEachPlant(function(plant)
			local slope = Shape.slopeAt(plant.x, plant.z)
			local material = Surface.materialAt(plant.x, plant.z, plant.y, slope)
			if material == "Grass" or material == "LeafyGrass" then
				all += 1
				moving += if material == "Grass" then 1 else 0
			end
		end)
		assert(moving / all > 0.5, `only {moving / all} is Grass`)
	end,

	["points along the river stay in it and flow to the sea"] = function()
		local length = RiverFlow.length()
		for along = 0, length, 10 do
			for _, side in { -Look.river.halfWidth, 0, Look.river.halfWidth } do
				local x, z = RiverFlow.pointAt(along, side)
				local toRiver = Shape.distanceToRiver(x, z)
				assert(toRiver <= Look.river.halfWidth + 0.01, `{along}, {side} is {toRiver} away`)
			end
			local x, z = RiverFlow.pointAt(along, 0)
			local found = RiverFlow.nearest(x, z)
			assert(math.abs(found - along) < 0.1, `{along} was found at {found}`)
		end
		local x, z = RiverFlow.pointAt(length, 0)
		assert(Shape.distanceInland(x, z) < 30, "the river doesn't reach the sea")
	end,

	["the pine forest has no flowers in it"] = function()
		local forest = Config.pineForest
		forEachPlant(function(plant)
			if
				Shape.distance(plant.x, plant.z, forest.x, forest.z) < forest.radius
				and plant.y > Config.lowMaxY
				and plant.y < Config.bundokMinY
			then
				assert(not FLOWERS[plant.kind], plant.kind)
			end
		end)
	end,

	["flowers are rare next to grass"] = function()
		local flowers, all = 0, 0
		forEachPlant(function(plant)
			all += 1
			flowers += if FLOWERS[plant.kind] then 1 else 0
		end)
		assert(flowers / all < 0.05, `{flowers} of {all} plants are flowers`)
	end,

	["the carnation appears in 1 of 10,000 matches"] = function()
		local found = 0
		for match = 0, 99999 do
			found += if Carnation.appears(match / 100000) then 1 else 0
		end
		assert(found == 10, `{found} in 100,000 matches`)
	end,

	["the carnation stands on dry grass, away from trees and plants"] = function()
		local taken = ResourceSpots.pick("Kahoy", 1)
		for seed = 1, 40 do
			local spot = Carnation.pickSpot(seed * 7919, taken)
			assert(spot, `seed {seed} has no place`)
			local soil = Surface.materialAt(spot.x, spot.z, spot.y, Shape.slopeAt(spot.x, spot.z))
			assert(soil == "Grass" or soil == "LeafyGrass", `it is on {soil}`)
			assert(spot.y > Shape.waterLevelAt(spot.x, spot.z, spot.y), "it is under water")
			for _, tree in taken do
				local gap = Shape.distance(spot.x, spot.z, tree.x, tree.z)
				assert(gap >= Look.carnation.clearance, `a tree is {gap} away`)
			end
		end
	end,

	["the carnation is not one of the normal plants"] = function()
		assert(Plants.scenery.Carnation == nil, "it would grow everywhere")
	end,

	["the peak has more grass than other places, and a few flowers"] = function()
		local mountain = Config.mountain
		assert(Shape.heightAt(mountain.x, mountain.z) > 200, "the peak moved")
		local plants, flowers, squares = 0, 0, 0
		for cellX = -2, 1 do
			for cellZ = -7, -5 do
				squares += 1
				for _, plant in Scenery.plantsIn(cellX, cellZ) do
					plants += 1
					flowers += if FLOWERS[plant.kind] then 1 else 0
				end
			end
		end
		local each, share = plants / squares, flowers / plants
		assert(each > 17 and each < 28, `{each} plants per square`)
		assert(share > 0.05 and share < 0.15, `{share} of them are flowers`)
	end,

	["trees fit their ground, and every tree has a model, a trunk and a stump"] = function()
		assert(TreePlants.kindFor(60, 1.4) == "Pine")
		assert(TreePlants.kindFor(6, 0.8) == "LeafyTree")
		assert(TreePlants.kindFor(6, 1.4) == "TallTree")
		for _, kind in { "Pine", "LeafyTree", "TallTree" } do
			assert(Plants.markers[kind] and TreePlants.trunks[kind], kind)
			assert(Plants.markers[`{kind}Roots`], `{kind} has no roots`)
			assert(Plants.markers[TreePlants.stumps[kind]], `{kind} has no stump`)
		end
	end,

	["the shipwreck lies on the waterline, far from every spawn"] = function()
		local wreck = Shipwreck.place()
		assert(math.abs(Shape.heightAt(wreck.x, wreck.z)) < 1, "it is off the waterline")
		local bow = Shape.distanceInland(wreck.x + wreck.bowX * 30, wreck.z + wreck.bowZ * 30)
		assert(bow > 15 and bow < 40, `the bow is {bow} up the beach`)
		assert(Shape.distanceToRiver(wreck.x, wreck.z) > 100, "it is in the river's mouth")
		local seenFrom = 0
		for index, spawnPlace in Spawns.all() do
			local gap = Shape.distance(wreck.x, wreck.z, spawnPlace.x, spawnPlace.z)
			assert(gap > Config.shipwreck.radius + 40, `spawn {index} is only {gap} away`)
			seenFrom += if gap < 230 then 1 else 0
		end
		assert(seenFrom >= 10, `only {seenFrom} spawns are close enough to see it well`)
	end,

	["the shipwreck gives no dry place, and nobody can build on it"] = function()
		for index, solid in WreckShape.solids do
			for _, x in { -0.5, 0.5 } do
				for _, z in { -0.5, 0.5 } do
					local top = solid.place[2]
						+ solid.turn[2][1] * solid.size[1] * x
						+ solid.turn[2][2] * solid.size[2] * 0.5
						+ solid.turn[2][3] * solid.size[3] * z
					-- The deepest flood has to reach over a player's head there.
					assert(top < Config.maxFloodY - 4, `block {index} is {top} high`)
				end
			end
		end
		local wreck = Shipwreck.place()
		for along = -35, 35, 5 do
			local x, z = wreck.x + wreck.bowX * along, wreck.z + wreck.bowZ * along
			assert(not Zones.canBuildAt(x, 12, z), `building at {along}`)
		end
	end,

	["turning pieces doesn't move them"] = function()
		local turn = PieceTurns.times(PieceTurns.turnY(50), PieceTurns.turnX(20))
		local made = PieceTurns.piece("Block", { 1, 1, 1 }, { 0, 0, 0 }, { 3, 2, -4 }, turn)
		local yaw = math.rad(made.yaw)
		assert(math.abs(-math.sin(yaw) * made.out - 3) < 1e-6, "x moved")
		assert(math.abs(-math.cos(yaw) * made.out + 4) < 1e-6, "z moved")
		local again = PieceTurns.times(
			PieceTurns.times(PieceTurns.turnY(made.yaw), PieceTurns.turnX(made.tilt)),
			PieceTurns.times(PieceTurns.turnZ(made.roll), PieceTurns.turnY(made.spin or 0))
		)
		for row = 1, 3 do
			for column = 1, 3 do
				assert(math.abs(again[row][column] - turn[row][column]) < 1e-6, "it turned")
			end
		end
	end,
}
