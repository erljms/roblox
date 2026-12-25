--!strict
-- Decides which plants grow where. The same square always gets the same plants, so every player sees the
-- same island.

local Config = require("../Config/Island")
local Look = require("../Config/Scenery")
local NumberStream = require("./NumberStream")
local Shape = require("./Shape")
local Surface = require("./Surface")

export type Plant = { kind: string, x: number, y: number, z: number, turn: number, scale: number }

local Scenery = {}

local FLOWERS = { "Daisies", "Everlasting", "Milflores" }
local PATCH_EDGE = 0.12
local FOREST_FERNS = 0.65
local REED_DISTANCE = 32

-- Which flower belongs to the patch at a point, or nil between patches.
local function flowerAt(x: number, z: number): string?
	local size = Look.plants.patchSize
	for index, flower in FLOWERS do
		if math.noise(x / size + index * 7.3, z / size + 0.6, index * 3.1) > PATCH_EDGE then
			return flower
		end
	end
	return nil
end

-- `roll` is a random number from 0 to 1.
local function kindAt(x: number, z: number, height: number, slope: number, roll: number): string?
	local field, shop = Config.strawberryField, Config.shop
	if
		Shape.distance(x, z, field.x, field.z) < field.radius
		or Shape.distance(x, z, shop.x, shop.z) < Look.plants.clearOfShop
	then
		return nil
	end

	local material = Surface.materialAt(x, z, height, slope)
	if material == "Sand" then
		if height < 0.8 then
			return nil
		elseif Shape.distanceToRiver(x, z) < REED_DISTANCE then
			return if roll < 0.7 then "Reeds" else nil
		end
		return if roll < 0.12 then "Shells" else nil
	elseif material == "Slate" then
		return if height > Config.lowMaxY and roll < 0.3 then "Pebbles" else nil
	elseif material ~= "Grass" and material ~= "LeafyGrass" then
		-- Bare soil has to stay bare, because it warns players about landslides.
		return nil
	end

	local forest = Config.pineForest
	if
		height > Config.lowMaxY
		and Shape.distance(x, z, forest.x, forest.z) < forest.radius
		and roll < FOREST_FERNS
	then
		return "Fern"
	end

	local flower = flowerAt(x, z)
	if flower and roll < 0.55 then
		return flower
	elseif roll < 0.62 then
		return "Tuft"
	elseif roll < 0.66 then
		return "Fern"
	elseif roll < 0.7 then
		return "Pebbles"
	end
	return nil
end

-- The square that holds a point.
function Scenery.cellAt(x: number, z: number): (number, number)
	local size = Look.plants.cellSize
	return math.floor(x / size), math.floor(z / size)
end

-- Every plant in one square.
function Scenery.plantsIn(cellX: number, cellZ: number): { Plant }
	local tries = Look.plants.triesPerSide
	local gap = Look.plants.cellSize / tries
	local random = NumberStream.new((cellX + 500) * 1009 + (cellZ + 500) * 7919)
	-- The first few numbers of nearby seeds look alike.
	for _ = 1, 5 do
		random()
	end

	local plants: { Plant } = {}
	for i = 0, tries - 1 do
		for k = 0, tries - 1 do
			local x = cellX * Look.plants.cellSize + (i + random()) * gap
			local z = cellZ * Look.plants.cellSize + (k + random()) * gap
			local roll, turn, scale = random(), random() * 2 * math.pi, 0.8 + random() * 0.5
			local height = Shape.heightAt(x, z)
			-- Under the sea, the river or the stream.
			if height < Shape.waterLevelAt(x, z, height) + 0.3 then
				continue
			end
			local kind = kindAt(x, z, height, Shape.slopeAt(x, z), roll)
			if kind then
				table.insert(
					plants,
					{ kind = kind, x = x, y = height, z = z, turn = turn, scale = scale }
				)
			end
		end
	end
	return plants
end

return Scenery
