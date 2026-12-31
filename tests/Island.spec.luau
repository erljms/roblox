-- Tests for the island's rules in src/shared/Island.

local Cave = require("../src/shared/Island/Cave")
local CaveStones = require("../src/shared/Island/CaveStones")
local Config = require("../src/shared/Config/Island")
local Landslides = require("../src/shared/Island/Landslides")
local ResourceSpots = require("../src/shared/Island/ResourceSpots")
local RiverFlow = require("../src/shared/Island/RiverFlow")
local Shape = require("../src/shared/Island/Shape")
local Spawns = require("../src/shared/Island/Spawns")
local Surface = require("../src/shared/Island/Surface")
local Voxels = require("../src/shared/Island/Voxels")
local Zones = require("../src/shared/Island/Zones")

local STEP = 8
local EDGE = Config.coast.radius + 40
local FAR_SEA = Config.coast.radius + 120

local function forEachPoint(visit: (x: number, z: number, height: number) -> ())
	for x = -EDGE, EDGE, STEP do
		for z = -EDGE, EDGE, STEP do
			visit(x, z, Shape.heightAt(x, z))
		end
	end
end

local function expectArea(name: string, place: Config.Place, area: string)
	local found = Zones.areaAt(place.x, place.z)
	assert(found == area, `{name} is in {found}, expected {area}`)
end

-- The middle of the first cave room.
local function roomCenter(): Config.CavePoint
	return Config.cave.points[4]
end

return {
	["low ground is about half of the land"] = function()
		local counts = { Low = 0, Hills = 0, Bundok = 0 }
		local land = 0
		forEachPoint(function(x, z, height)
			if height > 0 then
				land += 1
				counts[Zones.areaAt(x, z)] += 1
			end
		end)
		local low, bundok = counts.Low / land, counts.Bundok / land
		assert(low > 0.45 and low < 0.58, `low ground is {low}`)
		assert(bundok > 0.07 and bundok < 0.15, `bundok is {bundok}`)
	end,

	["the hills and bundok stay above the deepest flood"] = function()
		forEachPoint(function(x, z, height)
			if Zones.areaAt(x, z) ~= "Low" then
				assert(height > Config.maxFloodY, `{x}, {z} is only {height} high`)
			end
		end)
	end,

	["ground that is dry but counts as Low is only a steep, narrow strip"] = function()
		assert(Config.lowMaxY - Config.maxFloodY <= 1, "the strip got taller")
		for x = -EDGE, EDGE, 2 do
			for z = -EDGE, EDGE, 2 do
				local height = Shape.heightAt(x, z)
				if height > Config.maxFloodY and height <= Config.lowMaxY then
					local slope = Shape.slopeAt(x, z)
					assert(slope > 25, `{x}, {z} is dry, Low and only {slope} degrees steep`)
				end
			end
		end
	end,

	["low ground is flat enough for an even flood"] = function()
		forEachPoint(function(x, z, height)
			local plain = Shape.distanceInland(x, z) > 60
				and Shape.distanceToRiver(x, z) > 40
				and Shape.distance(x, z, Config.mountain.x, Config.mountain.z) > 880
			if plain then
				assert(math.abs(height - 6) < 1, `{x}, {z} is {height} high`)
			end
		end)
	end,

	["every place is in the right area"] = function()
		expectArea("shop", Config.shop, "Low")
		expectArea("strawberry field", Config.strawberryField, "Low")
		expectArea("pine forest", Config.pineForest, "Hills")
		expectArea("rice terraces", Config.terraces, "Hills")
		expectArea("ruins 1", Config.ruins[1], "Low")
		expectArea("ruins 2", Config.ruins[2], "Low")
		expectArea("ruins 3", Config.ruins[3], "Hills")
		expectArea("iron cave", roomCenter(), "Bundok")
	end,

	["the rice terraces are one long set of wide flat steps"] = function()
		local terraces, mountain = Config.terraces, Config.mountain
		local longest = 0
		for angle = terraces.fromAngle + 3, terraces.toAngle - 3, 4 do
			local flat, total = 0, 0
			local heights = {}
			local alongX, alongZ = math.sin(math.rad(angle)), math.cos(math.rad(angle))
			for distance = terraces.top - 30, terraces.bottom + 30, 2 do
				local x, z = mountain.x + alongX * distance, mountain.z + alongZ * distance
				if Shape.terraceShare(x, z) >= 1 and Shape.terracePathShare(x, z) <= 0 then
					total += 1
					if Shape.slopeAt(x, z) < 5 then
						flat += 1
						heights[Shape.heightAt(x, z)] = true
					end
				end
			end
			-- Paths go up at some of these angles.
			if total > 0 then
				local steps = 0
				for _ in heights do
					steps += 1
				end
				assert(flat / total > 0.7, `only {flat / total} is flat at {angle}`)
				assert(steps >= 4 and steps <= 7, `{steps} different steps at {angle}`)
				longest += math.rad(4) * (terraces.top + terraces.bottom) / 2
			end
		end
		assert(longest > 450, `the steps are only {longest} studs long`)
	end,

	["the paths through the terraces are gentle and bare"] = function()
		local terraces, mountain = Config.terraces, Config.mountain
		for _, angle in terraces.pathAngles do
			local alongX, alongZ = math.sin(math.rad(angle)), math.cos(math.rad(angle))
			for distance = terraces.top + 30, terraces.bottom - 30, 2 do
				local x, z = mountain.x + alongX * distance, mountain.z + alongZ * distance
				local height, slope = Shape.heightAt(x, z), Shape.slopeAt(x, z)
				assert(slope < 30, `{slope} degrees at {x}, {z}`)
				assert(Surface.materialAt(x, z, height, slope) == "Ground", `not dirt at {x}, {z}`)
			end
		end
	end,

	["the river and sea are under water"] = function()
		for _, point in Config.river.path do
			assert(
				Shape.heightAt(point.x, point.z) < -3,
				`the river is dry at {point.x}, {point.z}`
			)
		end
		assert(Shape.heightAt(FAR_SEA, 0) < -10, "the sea is too shallow")
		assert(Zones.areaAt(FAR_SEA, 0) == "Low", "the sea should be Low")
	end,

	["the hill behind the waterfall is a high cliff"] = function()
		local pool = Config.river.path[1]
		local away = Shape.distance(pool.x, pool.z, Config.mountain.x, Config.mountain.z)
		local x = pool.x + (Config.mountain.x - pool.x) / away * 50
		local z = pool.z + (Config.mountain.z - pool.z) / away * 50
		assert(Shape.heightAt(x, z) > 40, `the top is only {Shape.heightAt(x, z)} high`)
	end,

	["the cave is inside the mountain and can be entered"] = function()
		local room = roomCenter()
		assert(Cave.contains(room.x, room.floor + 3, room.z), "the room should be in the cave")
		assert(not Cave.contains(room.x, room.floor - 5, room.z), "under the floor isn't")
		local top = Shape.heightAt(room.x, room.z)
		assert(not Cave.contains(room.x, top + 3, room.z), "on top of the mountain isn't")
		assert(top > room.floor + 45, "the roof is too thin")

		-- Walk in from the yard: flat all the way to a tall opening in the rock.
		local yard, first = Config.cave.yard.path, Config.cave.points[1]
		local outside = yard[1]
		assert(not Cave.contains(outside.x, first.floor + 3, outside.z), "the yard isn't cave")
		for x = outside.x + 20, first.x + 10 do
			local ground = Shape.heightAt(x, first.z)
			assert(math.abs(ground - first.floor) < 1.5, `the yard is {ground} high at {x}`)
		end
		local behind = Config.cave.doorX + 11
		assert(Cave.contains(behind, first.floor + 1, first.z), "the opening is blocked")
		assert(Cave.contains(behind, first.floor + 12, first.z), "the opening is too low")
		assert(Shape.heightAt(behind, first.z) > first.floor + 17, "no rock over the opening")
	end,

	["nobody can climb the rock beside the waterfall"] = function()
		local materials = setmetatable({}, {
			__index = function(_, name)
				return name
			end,
		}) :: any
		local block = Voxels.BLOCK
		local size = 32 * block
		local pool = Config.river.path[1]
		local walls = 0

		for cornerX = 256, 384, size do
			for cornerZ = 128, 384, size do
				local chunk = Voxels.chunk(cornerX, cornerZ, 32, materials)
				for i = 1, 32 do
					for k = 1, 32 do
						local x = cornerX + (i - 0.5) * block
						local z = cornerZ + (k - 0.5) * block
						-- Up to 80 studs from the pool, only where the river's walls are.
						if
							Shape.distance(x, z, pool.x, pool.z) > 80
							or Shape.distanceToRiver(x, z) > 36
						then
							continue
						end
						local top = Shape.hillHeightAt(x, z)
						for j = 1, #chunk.solid[i] - 1 do
							local y = chunk.bottomY + (j - 1) * block
							if y >= 8 and y + block * 2 < top - 4 then
								-- A block with less rock above it than in it is a ledge.
								local here, above = chunk.solid[i][j][k], chunk.solid[i][j + 1][k]
								assert(above >= here, `a ledge at {x}, {y}, {z}`)
								if here > 0 then
									walls += 1
								end
							end
						end
					end
				end
			end
		end
		assert(walls > 100, `only found {walls} blocks of wall`)

		for _, side in { -40, 0, 40 } do
			local ground = Shape.heightAt(pool.x + side, pool.z)
			assert(not Zones.canBuildAt(pool.x + side, ground, pool.z), "stairs beside the falls")
		end
	end,

	["the river bank under the rock is low ground without building"] = function()
		-- Beside the river, further from the falls than their own building limit.
		local x, z = 426, 336
		local top = Shape.heightAt(x, z)
		assert(top > 40, "the rock should stick out here")
		assert(Zones.areaAt(x, z, 8) == "Low", "the bank under the rock floods")
		assert(not Zones.canBuildAt(x, 8, z), "building under the rock")
		assert(Zones.areaAt(x, z, top + 3) == "Hills", "the top of the rock is in the hills")
		assert(Zones.canBuildAt(x, top, z), "building on top of the rock")

		-- Further down there are no walls, only a low bank.
		local bend = Config.river.path[3]
		assert(not Shape.isInGorge(bend.x + 25, 6, bend.z), "the low river has no walls")
	end,

	["the stream runs to the edge of the waterfall and stays in its bed"] = function()
		local stream = Config.stream
		for index = 1, #stream.path - 1 do
			local from, to = stream.path[index], stream.path[index + 1]
			for share = if index == 1 then 0.3 else 0, 1, 0.1 do
				local x = from.x + (to.x - from.x) * share
				local z = from.z + (to.z - from.z) * share
				local ground = Shape.heightAt(x, z)
				assert(Shape.waterLevelAt(x, z, ground) == stream.waterY, `dry at {x}, {z}`)
				assert(stream.waterY - ground > 3, `too shallow at {x}, {z}`)
				assert(not Zones.canBuildAt(x, ground, z), "building in the stream")
			end
		end

		-- Just outside the water the banks are higher than it, except at the cliff.
		local pool = Config.river.path[1]
		for x = 260, 400, 2 do
			for z = 140, 260, 2 do
				local distance = Shape.distanceToStream(x, z)
				local nearCliff = Shape.distance(x, z, pool.x, pool.z) < 30
				if distance > 3 and distance < 6 and not nearCliff then
					local ground = Shape.heightAt(x, z)
					assert(ground > stream.waterY, `the bank is only {ground} at {x}, {z}`)
				end
			end
		end
		assert(Shape.heightAt(pool.x, pool.z) < -8, "the pool is too shallow")
	end,

	["the cave tunnel is open all the way"] = function()
		local points = Config.cave.points
		for index = 2, #points - 1 do
			local from, to = points[index], points[index + 1]
			for share = 0, 1, 0.1 do
				local x = from.x + (to.x - from.x) * share
				local z = from.z + (to.z - from.z) * share
				local floor = from.floor + (to.floor - from.floor) * share
				assert(Cave.contains(x, floor + 1, z), `blocked at {x}, {z}`)
				assert(Cave.contains(x, floor + 7, z), `too low at {x}, {z}`)
			end
		end
	end,

	["the closed tunnel goes on from the last room and holds no iron"] = function()
		local cave = Config.cave
		local tunnel, last = cave.closedTunnel, cave.points[#cave.points]
		assert(tunnel[1].x == last.x and tunnel[1].z == last.z, "it doesn't start in the last room")
		assert(cave.closedFrom >= last.radius, "the blocks reach into the room")
		for index = 1, #tunnel - 1 do
			local from, to = tunnel[index], tunnel[index + 1]
			for share = 0, 1, 0.1 do
				local x, z = from.x + (to.x - from.x) * share, from.z + (to.z - from.z) * share
				assert(Cave.contains(x, from.floor + 1, z), `not cave at {x}, {z}, so it stays dry`)
				assert(not Zones.canBuildAt(x, from.floor, z), "building in the closed tunnel")
			end
		end
		for _, spot in ResourceSpots.pick("Iron", 3) do
			local alongX, alongZ = tunnel[2].x - tunnel[1].x, tunnel[2].z - tunnel[1].z
			local along = ((spot.x - last.x) * alongX + (spot.z - last.z) * alongZ)
				/ math.sqrt(alongX * alongX + alongZ * alongZ)
			assert(along < cave.closedFrom - 2, "iron that nobody can reach")
		end
	end,

	["glowing stones stand on the cave's floor against its walls"] = function()
		for index, place in CaveStones.places() do
			local x, y, z = place.x, place.y, place.z
			assert(math.abs(Cave.distanceTo(x, y, z)) < 0.6, `stone {index} floats or is buried`)
			local wall = Cave.distanceTo(x, y + 2.5, z)
			assert(wall < 0 and wall > -4, `stone {index} is {-wall} from the wall`)
			for _, spot in ResourceSpots.pick("Iron", 3) do
				assert(Shape.distance(x, z, spot.x, spot.z) > 4, "iron inside a glowing stone")
			end
		end
	end,

	["the river is deep in the middle and gets shallow at its sides and at the sea"] = function()
		local bend, before = Config.river.path[2], Config.river.path[4]
		assert(Shape.riverFloorAt(bend.x, bend.z) <= -11, "not deep enough")
		assert(Shape.riverFloorAt(before.x, before.z) > -11.5, "no shallower toward the sea")
		local path = RiverFlow.river
		for along = 60, RiverFlow.length(path) - 60, 20 do
			for _, sign in { -1, 1 } do
				local x, z = RiverFlow.pointAt(path, along, 18 * sign)
				-- Players stand up in water less deep than 2.5.
				local depth = -Shape.heightAt(x, z)
				-- On the inside of a bend this is closer to the middle.
				if Shape.distanceToRiver(x, z) > 17.9 then
					assert(depth > 0 and depth < 2.6, `{depth} deep beside the bank at {x}, {z}`)
				end
			end
		end
	end,

	["building is blocked only where it should be"] = function()
		local shop, room, bend = Config.shop, roomCenter(), Config.river.path[2]
		assert(not Zones.canBuildAt(shop.x, 6, shop.z), "at the shop")
		assert(not Zones.canBuildAt(room.x, room.floor, room.z), "in the cave")
		assert(not Zones.canBuildAt(bend.x, 0, bend.z), "in the river")
		assert(not Zones.canBuildAt(FAR_SEA, 0, 0), "in the sea")
		for _, spawnPlace in Spawns.all() do
			assert(not Zones.canBuildAt(spawnPlace.x, 4, spawnPlace.z), "at a spawn")
		end

		assert(Zones.canBuildAt(shop.x - 60, 6, shop.z), "low ground near the shop")
		local top = Shape.heightAt(room.x, room.z)
		assert(Zones.canBuildAt(room.x, top, room.z), "on the mountain above the cave")
		for _, area in Config.landslides.areas do
			local ground = Shape.heightAt(area.x, area.z)
			assert(Zones.canBuildAt(area.x, ground, area.z), "in a landslide area")
		end
	end,

	["landslide areas are steep and outside the low ground"] = function()
		for index, area in Config.landslides.areas do
			local total, count = 0, 0
			for x = -36, 36, 8 do
				for z = -36, 36, 8 do
					assert(Zones.areaAt(area.x + x, area.z + z) ~= "Low", `area {index} is too low`)
					total += Shape.slopeAt(area.x + x, area.z + z)
					count += 1
				end
			end
			assert(total / count > 20, `area {index} is only {total / count} degrees`)
		end
	end,

	["marked landslide areas are a landslide risk"] = function()
		for index, area in Config.landslides.areas do
			assert(Landslides.isRiskAt(area.x, area.z), `area {index} has no risk`)
			assert(
				Landslides.isRiskAt(area.x + 39, area.z - 39),
				`area {index}'s corner has no risk`
			)
		end
	end,

	["low ground above the flat part is always a landslide risk"] = function()
		local count = 0
		forEachPoint(function(x, z, height)
			if height > 7 and height <= Config.lowMaxY then
				count += 1
				assert(Landslides.isRiskAt(x, z), `{x}, {z} is {height} high with no risk`)
			end
		end)
		assert(count > 500, `only {count} points on the slope below the hills`)
	end,

	["flat low ground, beaches, river banks and the rest of the hills have no landslide risk"] = function()
		local half = Config.landslides.size / 2
		forEachPoint(function(x, z, height)
			for _, area in Config.landslides.areas do
				if math.abs(x - area.x) <= half and math.abs(z - area.z) <= half then
					return
				end
			end
			if height <= 6 or height > 26 then
				assert(not Landslides.isRiskAt(x, z), `{x}, {z} at {height} has a risk`)
			end
		end)
		assert(not Landslides.isRiskAt(Config.shop.x, Config.shop.z), "the shop has a risk")
	end,

	["no ground shows where a landslide can come"] = function()
		forEachPoint(function(x, z, height)
			local soil = Surface.materialAt(x, z, height, Shape.slopeAt(x, z))
			assert(soil ~= "Mud", `{x}, {z} is {soil}`)
		end)
	end,

	["most of the slope below the hills can be built on"] = function()
		local slope, buildable = 0, 0
		forEachPoint(function(x, z, height)
			if height > 7 and height <= Config.lowMaxY then
				slope += 1
				if Zones.canBuildAt(x, height, z) then
					buildable += 1
				end
			end
		end)
		assert(buildable / slope > 0.9, `only {buildable} of {slope} points can be built on`)
	end,

	["spawns are 20 groups of 5 on the beach"] = function()
		local spawns = Spawns.all()
		assert(#spawns == 100, `got {#spawns}`)
		for index, spawnPlace in spawns do
			local ground = Shape.heightAt(spawnPlace.x, spawnPlace.z)
			assert(ground > 1.5 and ground < 6, `spawn {index} is on ground {ground} high`)
			assert(spawnPlace.y > ground, `spawn {index} is under the ground`)
			local first = spawns[math.floor((index - 1) / 5) * 5 + 1]
			local apart = Shape.distance(spawnPlace.x, spawnPlace.z, first.x, first.z)
			assert(apart < 15, `spawn {index} is {apart} from its group`)
		end

		local centers = Spawns.groupCenters()
		for a = 1, #centers do
			for b = a + 1, #centers do
				local apart = Shape.distance(centers[a].x, centers[a].z, centers[b].x, centers[b].z)
				assert(apart > 150, `groups {a} and {b} are only {apart} apart`)
			end
		end
	end,

	["every match gets all its resource spots, in the right areas"] = function()
		local areas =
			{ Bato = "Hills", Iron = "Bundok", Kogon = "Low", Strawberry = "Low", Kamote = "Low" }
		for seed = 1, 25 do
			for _, kind in ResourceSpots.kinds do
				local spots = ResourceSpots.pick(kind, seed * 39916)
				local rule: Config.SpotRule = Config.spots.rules[kind]
				assert(#spots == rule.amount, `seed {seed}: {#spots} of {rule.amount} {kind}`)
				for index, spot in spots do
					local expected = areas[kind]
					local area = Zones.areaAt(spot.x, spot.z)
					assert(expected == nil or area == expected, `{kind} in {area}`)
					if kind == "Iron" then
						assert(Cave.contains(spot.x, spot.y + 1, spot.z), "Iron outside the cave")
					elseif kind == "Fish" then
						local bed = Shape.heightAt(spot.x, spot.z)
						assert(bed <= spot.y and spot.y < -1.5, `Fish at {spot.y}`)
						-- A player at the surface has to reach it.
						assert(spot.y > -8, `Fish at {spot.y} is too deep`)
					end
					for other = index + 1, #spots do
						local apart = Shape.distance(spot.x, spot.z, spots[other].x, spots[other].z)
						assert(apart >= rule.spacing, `two {kind} only {apart} apart`)
					end
				end
			end
		end
	end,

	["most Kahoy is in the pine forest, even in a small match"] = function()
		local forest = Config.pineForest
		local seeds, first = 10, 150
		local inForest = 0
		for seed = 1, seeds do
			local spots = ResourceSpots.pick("Kahoy", seed)
			for index = 1, first do
				local spot = spots[index]
				if Shape.distance(spot.x, spot.z, forest.x, forest.z) <= forest.radius then
					inForest += 1
				end
			end
		end
		local share = inForest / (seeds * first)
		assert(share > 0.5 and share < 0.65, `{share} of the first {first}`)
	end,

	["the same seed repeats and another seed differs"] = function()
		local first = ResourceSpots.pick("Bato", 11)
		local again = ResourceSpots.pick("Bato", 11)
		local other = ResourceSpots.pick("Bato", 12)
		local same = 0
		for index, spot in first do
			assert(spot.x == again[index].x and spot.z == again[index].z, "the same seed changed")
			if spot.x == other[index].x then
				same += 1
			end
		end
		assert(same == 0, `{same} spots didn't change`)
	end,

	["terrain blocks match the shape, the sea and the cave"] = function()
		local materials = { Air = "Air" }
		for _, name in Surface.materials do
			materials[name] = name
		end

		-- Reads the solid and water share of the block that holds a point.
		local function readBlock(x: number, y: number, z: number): (number, number)
			local size = 32 * Voxels.BLOCK
			local cornerX, cornerZ = math.floor(x / size) * size, math.floor(z / size) * size
			local chunk = Voxels.chunk(cornerX, cornerZ, 32, materials)
			local i = (x - cornerX) // Voxels.BLOCK + 1
			local j = (y - chunk.bottomY) // Voxels.BLOCK + 1
			local k = (z - cornerZ) // Voxels.BLOCK + 1
			if chunk.solid[i][j] == nil and y < chunk.waterTopY then
				-- Filled as one big block of water.
				return 0, 1
			end
			return chunk.solid[i][j][k], chunk.liquid[i][j][k]
		end

		local solid, liquid = readBlock(FAR_SEA, -2, 0)
		assert(solid == 0 and liquid == 1, "the sea should be full up to height 0")
		solid, liquid = readBlock(FAR_SEA, -6, 0)
		assert(solid == 0 and liquid == 1, "the sea should be water")
		solid, liquid = readBlock(Config.shop.x, 2, Config.shop.z)
		assert(solid > 0.9 and liquid < 0.1, "low ground should be solid")
		local room = roomCenter()
		solid, liquid = readBlock(room.x, room.floor + 2, room.z)
		assert(solid == 0 and liquid == 0, "the cave room should be empty and dry")
		solid = readBlock(room.x, room.floor - 6, room.z)
		assert(solid == 1, "the cave floor should be solid")
		solid = readBlock(room.x, room.floor + 44, room.z)
		assert(solid == 1, "the cave roof should be solid")

		-- The real blocks must leave room to walk from the yard to the last room.
		local from = Config.cave.yard.path[1]
		for _, point in Config.cave.points do
			for share = 0, 1, 0.25 do
				local x = from.x + (point.x - from.x) * share
				local z = from.z + (point.z - from.z) * share
				for y = 110, 114, 4 do
					solid = readBlock(x, y, z)
					assert(solid < 0.5, `the way into the cave is blocked at {x}, {y}, {z}`)
				end
			end
			from = point
		end
	end,
}
