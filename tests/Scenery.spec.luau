-- Tests for the island's plants in src/shared/Island/Scenery and Plants.

local Carnation = require("../src/shared/Island/Carnation")
local Config = require("../src/shared/Config/Island")
local Fish = require("../src/shared/Config/Fish")
local CutShapes = require("../src/shared/Island/CutShapes")
local Landslides = require("../src/shared/Island/Landslides")
local Look = require("../src/shared/Config/Scenery")
local NumberStream = require("../src/shared/Island/NumberStream")
local PieceTurns = require("../src/shared/Island/PieceTurns")
local Plants = require("../src/shared/Island/Plants")
local ResourceSpots = require("../src/shared/Island/ResourceSpots")
local RiverFlow = require("../src/shared/Island/RiverFlow")
local RiverView = require("../src/shared/Island/RiverView")
local Scenery = require("../src/shared/Island/Scenery")
local SeaCreatures = require("../src/shared/Island/SeaCreatures")
local SeaFloor = require("../src/shared/Island/SeaFloor")
local SeaPlants = require("../src/shared/Island/SeaPlants")
local SeaSwim = require("../src/shared/Island/SeaSwim")
local Shape = require("../src/shared/Island/Shape")
local Shipwreck = require("../src/shared/Island/Shipwreck")
local Spawns = require("../src/shared/Island/Spawns")
local Surface = require("../src/shared/Island/Surface")
local TreePlants = require("../src/shared/Island/TreePlants")
local WaterPlants = require("../src/shared/Island/WaterPlants")
local WaterScenery = require("../src/shared/Island/WaterScenery")
local WreckShape = require("../src/shared/Island/WreckShape")
local Zones = require("../src/shared/Island/Zones")

-- The whole map, with the sea.
local REACH = math.ceil(Config.terrain.wallDistance / Look.plants.cellSize)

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

	["plants stay off water, bare soil, the store and the strawberry field"] = function()
		local field, shop = Config.strawberryField, Config.shop
		forEachPlant(function(plant)
			local x, z = plant.x, plant.z
			if
				WaterScenery.waterAt(x, z, Shape.heightAt(x, z)) or SeaPlants.heights[plant.kind]
			then
				return
			end
			local where = `{plant.kind} at {x}, {z}`
			assert(plant.y > Shape.waterLevelAt(x, z, plant.y), `{where} is under water`)
			local soil = Surface.materialAt(x, z, plant.y, Shape.slopeAt(x, z))
			assert(soil ~= "Ground" or plant.kind == "Pebbles", `{where} is on {soil}`)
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

	["only foam floats, and it lies on the river or the stream around a stone"] = function()
		local river, stream = 0, 0
		forEachPlant(function(plant)
			assert((plant.floats == true) == (plant.kind == "Foam"), `{plant.kind} floats`)
			if plant.floats then
				local waterY =
					WaterScenery.waterAt(plant.x, plant.z, Shape.heightAt(plant.x, plant.z))
				assert(waterY and math.abs(plant.y - waterY) < 0.1, `foam at {plant.y}`)
				if waterY == Config.seaLevel then
					river += 1
				else
					stream += 1
				end
			end
		end)
		assert(river > 60, `{river} stones stick out of the river`)
		assert(stream >= 5, `{stream} stones stick out of the stream`)
	end,

	["stones of every size stand on the bed, all across the river"] = function()
		-- Counts per kind near the middle and near the sides.
		local middle: { [string]: number }, sides: { [string]: number } = {}, {}
		forEachPlant(function(plant)
			if WaterPlants.stones[plant.kind] then
				local bed = Shape.heightAt(plant.x, plant.z)
				assert(plant.y == bed, `{plant.kind} hangs {plant.y - bed} above the bed`)
				if bed < 0 then
					local counts = if Shape.distanceToRiver(plant.x, plant.z) < 11
						then middle
						else sides
					counts[plant.kind] = (counts[plant.kind] or 0) + 1
				end
			end
		end)
		for kind in WaterPlants.stones do
			assert((middle[kind] or 0) >= 10, `{middle[kind]} {kind} in the middle`)
			assert((sides[kind] or 0) >= 5, `{sides[kind]} {kind} at the sides`)
		end
	end,

	["corals and seaweed stand on the sea floor, under water and away from the wreck"] = function()
		local onReef = 0
		forEachPlant(function(plant)
			local height = SeaPlants.heights[plant.kind]
			if height == nil then
				return
			end
			local where = `{plant.kind} at {plant.x}, {plant.z}`
			assert(plant.y == Shape.heightAt(plant.x, plant.z), `{where} floats`)
			assert(plant.y + height * plant.scale < Config.seaLevel - 1, `{where} sticks out`)
			assert(plant.scale > 0.2, `{where} is only {plant.scale} large`)
			assert(not Shipwreck.isNear(plant.x, plant.z), `{where} is in the wreck`)
			assert(Shape.distanceInland(plant.x, plant.z) < 0, `{where} is on land`)
			onReef += if SeaFloor.isReef(plant.x, plant.z) then 1 else 0
		end)
		assert(onReef > 1000, `only {onReef} on reefs`)
	end,

	["the heights of sea plants are right"] = function()
		for kind, model in SeaPlants.models do
			local top = 0
			for _, piece in model do
				local tilt, roll = math.rad(piece.tilt), math.rad(piece.roll)
				local spin = math.rad(piece.spin or 0)
				local size = piece.size
				-- How much each side of the piece points up after its turns.
				local x = math.cos(tilt) * math.sin(roll) * math.cos(spin)
					+ math.sin(tilt) * math.sin(spin)
				local y = math.cos(tilt) * math.cos(roll)
				local z = math.cos(tilt) * math.sin(roll) * math.sin(spin)
					- math.sin(tilt) * math.cos(spin)
				local up = (math.abs(x) * size[1] + math.abs(y) * size[2] + math.abs(z) * size[3])
					/ 2
				top = math.max(top, piece.y + up)
			end
			local height = SeaPlants.heights[kind]
			assert(height and top <= height + 0.35 and top > height * 0.7, `{kind} is {top} high`)
		end
	end,

	["the coral reef for testing is a real reef near the shore"] = function()
		local wreck = Shipwreck.place()
		local x, z = SeaFloor.findReef(wreck.x, wreck.z)
		assert(SeaFloor.isReef(x, z), `no reef at {x}, {z}`)
		assert(Shape.distance(x, z, wreck.x, wreck.z) < 450, "it is far from the wreck")
	end,

	["fish swim only in free water, and leave when a player comes"] = function()
		local random = NumberStream.new(77)
		for index = 1, 30 do
			local angle = index / 30 * 2 * math.pi
			local x, z = math.cos(angle) * 1230, math.sin(angle) * 1230
			local swimmer = SeaSwim.new(random, x, z, index % 3 == 0)
			if swimmer == nil then
				continue
			end
			for _ = 1, 1500 do
				if
					SeaSwim.hasArrived(swimmer)
					or not SeaSwim.step(swimmer, 1 / 30, 5, Look.swimming.turnSpeed)
				then
					SeaSwim.turn(swimmer, random)
				end
				assert(SeaSwim.isFree(swimmer.x, swimmer.z), "it left the open water")
				local floor = Shape.heightAt(swimmer.x, swimmer.z)
				assert(swimmer.y > floor + 1 and swimmer.y <= -2.9, `it is at {swimmer.y}`)
			end
			-- A player just inland of it.
			local playerX, playerZ = swimmer.x * 0.992, swimmer.z * 0.992
			local before = Shape.distance(swimmer.x, swimmer.z, playerX, playerZ)
			SeaSwim.turn(swimmer, random, playerX, playerZ)
			for _ = 1, 45 do
				SeaSwim.step(swimmer, 1 / 30, 24, Look.swimming.turnSpeed * 4)
			end
			local after = Shape.distance(swimmer.x, swimmer.z, playerX, playerZ)
			assert(after > before + 5, `school {index} stayed: {before} to {after}`)
		end
		assert(SeaSwim.new(random, 0, 0, false) == nil, "fish on land")
	end,

	["river and sea creatures live in one place only, and none is only for looks"] = function()
		local home: { [string]: string } = {}
		for name, kinds in SeaCreatures.homes do
			for _, kind in kinds do
				assert(home[kind] == nil, `{kind} lives in two places`)
				home[kind] = name
				local creature = assert(SeaCreatures.kinds[kind], kind)
				local onFloor = name == "RiverFloor" or name == "SeaFloor"
				assert(creature.swims ~= onFloor, `{kind} is in the wrong list`)
				assert(Plants.markers[kind] and not Plants.seaAnimals[kind], kind)
			end
		end
		for kind in SeaCreatures.kinds do
			assert(home[kind] or kind == Fish.golden.look, `{kind} lives nowhere`)
		end
	end,

	["solid stones help nobody up the waterfall or out of the flood"] = function()
		local pool = Config.river.path[1]
		for kind in Plants.solid do
			assert(Plants.scenery[kind], `there is no {kind}`)
		end
		forEachPlant(function(plant)
			if not Plants.solid[plant.kind] then
				return
			end
			local stone = WaterPlants.stones[plant.kind]
			if stone and plant.y < Config.seaLevel then
				local top = plant.y + stone.height * plant.scale
				assert(top < Config.maxFloodY - 4, `{plant.kind} reaches {top}`)
			end
			-- Only at the bottom of the cliff or on top of it, never in between.
			if Shape.distance(plant.x, plant.z, pool.x, pool.z) < 60 then
				local isBetween = plant.y > 3 and plant.y < Config.stream.waterY - 8
				assert(not isBetween, `{plant.kind} on the cliff at height {plant.y}`)
			end
		end)
	end,

	["every piece of a tree is made of wood or leaves"] = function()
		for kind, model in TreePlants.models do
			local materials: { [string]: boolean } = {}
			for _, piece in model do
				materials[assert(piece.material, `{kind} has a plain piece`)] = true
			end
			local hasLeaves = TreePlants.trunks[kind] ~= nil
			assert(materials.Wood, `{kind} has no wood`)
			assert((materials.Grass == true) == hasLeaves, `leaves of {kind}`)
		end
	end,

	["there are never too many plants on a screen"] = function()
		-- The most plants of one group around any square.
		local function most(isLarge: boolean, distance: number): number
			local amounts: { [number]: { [number]: number } } = {}
			for cellX = -REACH, REACH do
				amounts[cellX] = {}
				for cellZ = -REACH, REACH do
					amounts[cellX][cellZ] = 0
				end
			end
			forEachPlant(function(plant)
				if (Look.plants.largeKinds[plant.kind] == true) == isLarge then
					local x, z = Scenery.cellAt(plant.x, plant.z)
					amounts[x][z] += 1
				end
			end)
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
		local plants = Look.plants
		local computer = most(true, plants.distance) + most(false, plants.smallDistance)
		local phone = most(true, plants.phoneDistance) + most(false, plants.phoneSmallDistance)
		assert(computer < 1100, `{computer} on a computer`)
		assert(phone < 600, `{phone} on a phone`)
	end,

	["a cone keeps its point and its edge, and a round shape its size"] = function()
		-- How far a point in the direction of a plane sticks out of it.
		local function beyond(plane: CutShapes.Plane, out: number, y: number): number
			local up = math.rad(plane.up)
			return out * math.cos(up) + y * math.sin(up) - plane.distance
		end
		for _, plane in assert(CutShapes.planes("Cone", 8, 6, 8)) do
			assert(math.abs(beyond(plane, 0, 3)) < 0.001, "the point is cut off")
			assert(math.abs(beyond(plane, 4, -3)) < 0.001, "the edge is in the wrong place")
		end
		for _, plane in assert(CutShapes.planes("Round", 8, 6, 8)) do
			assert(plane.distance >= 3 and plane.distance <= 4, `cut at {plane.distance}`)
		end
		assert(CutShapes.planes("Block", 8, 6, 8) == nil)
	end,

	["models that stand everywhere are made of few, simple pieces"] = function()
		local groups =
			{ Plants.scenery, Plants.markers, Plants.seaAnimals } :: { { [string]: Plants.Model } }
		for _, models in groups do
			for kind, model in models do
				-- There is at most one carnation.
				if kind == "Carnation" then
					continue
				end
				assert(#model <= 60, `{kind} has {#model} pieces`)
				for _, piece in model do
					assert(piece.shape ~= "Ball", `{kind} has a ball, which needs many triangles`)
				end
			end
		end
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
		local path = RiverFlow.river
		local length = RiverFlow.length(path)
		for along = 0, length, 10 do
			for _, side in { -Look.river.halfWidth, 0, Look.river.halfWidth } do
				local x, z = RiverFlow.pointAt(path, along, side)
				local toRiver = Shape.distanceToRiver(x, z)
				assert(toRiver <= Look.river.halfWidth + 0.01, `{along}, {side} is {toRiver} away`)
			end
			local x, z = RiverFlow.pointAt(path, along, 0)
			local found = RiverFlow.nearest(path, x, z)
			assert(math.abs(found - along) < 0.1, `{along} was found at {found}`)
		end
		local x, z = RiverFlow.pointAt(path, length, 0)
		assert(Shape.distanceInland(x, z) < 30, "the river doesn't reach the sea")
	end,

	["foam on the stream stays on its water and flows to the waterfall"] = function()
		local path, river = RiverFlow.stream, Look.river
		local last = RiverFlow.length(path) - river.streamEnd
		for along = 0, last, 4 do
			for _, side in { -river.streamHalfWidth, 0, river.streamHalfWidth } do
				local x, z = RiverFlow.pointAt(path, along, side)
				local ground = Shape.heightAt(x, z)
				local waterY = Shape.waterLevelAt(x, z, ground)
				assert(waterY == Config.stream.waterY, `no water at {along}, {side}`)
				assert(ground < waterY, `ground at {along}, {side}`)
			end
		end
		local pool = Config.river.path[1]
		local x, z = RiverFlow.pointAt(path, last, 0)
		assert(Shape.distance(x, z, pool.x, pool.z) < 40, "it flows the wrong way")
	end,

	["the slopes where a landslide can come have plants like the ground around them"] = function()
		local count = 0
		forEachPlant(function(plant)
			if plant.y > 7 and Landslides.isRiskAt(plant.x, plant.z) then
				count += 1
			end
		end)
		assert(count > 300, `only {count} plants, so the slopes look different`)
	end,

	["the water is fastest where it falls, and calm further away"] = function()
		local river, stream = RiverFlow.river, RiverFlow.stream
		local fastest = Look.river.fallSpeed
		assert(RiverFlow.speedAt(river, 0) == fastest, "slow where it lands")
		assert(RiverFlow.speedAt(river, RiverFlow.length(river)) < 1.1, "too fast at the sea")
		assert(RiverFlow.speedAt(stream, RiverFlow.length(stream)) == fastest, "slow at the cliff")
		assert(RiverFlow.speedAt(stream, 0) < 1.5, "too fast in the pond")
		for along = 10, RiverFlow.length(river), 10 do
			local before = RiverFlow.speedAt(river, along - 10)
			assert(RiverFlow.speedAt(river, along) < before, `not slower at {along}`)
		end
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

	["the river is clear, the open sea is not, and a flood hides what is under it"] = function()
		for _, place in Config.river.path do
			assert(RiverView.clearShare(place.x, place.z, 0) == 1, "the river isn't clear")
			assert(RiverView.clearShare(place.x, place.z, 1) == 0, "clear in a flood")
		end
		assert(RiverView.clearShare(0, -1400, 0) == 0, "the sea changed")
		local last = 1
		for x = 345, 700, 5 do
			local share = RiverView.clearShare(x, 930, 0)
			assert(share <= last and last - share < 0.1, `jumps at {x}`)
			last = share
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
