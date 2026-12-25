--!strict
-- Decides which plants grow where. The same square always gets the same plants, so every player sees the
-- same island.

local Config = require("../Config/Island")
local Look = require("../Config/Scenery")
local NumberStream = require("./NumberStream")
local Shape = require("./Shape")
local Surface = require("./Surface")

export type Plant = {
	kind: string,
	x: number,
	y: number,
	z: number,
	turn: number,
	scale: number,
	-- Lies on the water instead of the ground.
	floats: boolean?,
}

local Scenery = {}

local FLOWERS = { "Daisies", "Everlasting", "Milflores", "Buttercups" }
local PATCH_EDGE = 0.18
-- How full a flower patch is.
local FLOWER_SHARE = 0.3
-- The forest floor is mostly bare, so the trees stand out.
local FOREST_FERNS = 0.14
local FOREST_BUSHES = 0.17
local REED_DISTANCE = 32
-- River banks are full of flowers this close to the middle of the river.
local BANK_DISTANCE = 46
-- Rocks stand where the river's bed is between these heights, along both sides.
local ROCK_LOWEST, ROCK_HIGHEST = -4, 0.3
local ROCK_SHARE = 0.55
local TILE_SHARE = 0.4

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
	elseif material == "Ground" then
		local onTrail = Shape.distanceToPath(Config.cave.trail, x, z) < Config.cave.trailWidth
		return if onTrail and slope < 25 and roll < TILE_SHARE then "StoneTiles" else nil
	elseif material == "Cobblestone" then
		if roll < TILE_SHARE then
			return "StoneTiles"
		end
		return if roll < 0.9 then "Tuft" else "Bush"
	elseif material ~= "Grass" and material ~= "LeafyGrass" then
		-- Bare soil has to stay bare, because it warns players about landslides.
		return nil
	end

	local forest = Config.pineForest
	if height > Config.lowMaxY and Shape.distance(x, z, forest.x, forest.z) < forest.radius then
		if roll < FOREST_FERNS then
			return "Fern"
		end
		return if roll < FOREST_BUSHES then "Bush" else nil
	end

	if height < Config.lowMaxY and Shape.distanceToRiver(x, z) < BANK_DISTANCE then
		if roll < 0.28 then
			return "Gumamela"
		elseif roll < 0.4 then
			return "Buttercups"
		elseif roll < 0.55 then
			return "Reeds"
		end
		return if roll < 0.8 then "Tuft" else nil
	end

	local flower = flowerAt(x, z)
	if flower and roll < FLOWER_SHARE then
		return flower
	elseif roll < 0.42 then
		return "Tuft"
	elseif roll < 0.45 then
		return "Fern"
	elseif roll < 0.47 then
		return "Bush"
	elseif roll < 0.485 then
		return "MossyRocks"
	elseif roll < 0.5 then
		return "Pebbles"
	end
	return nil
end

-- True in the shallow sides of the river, where rocks stand in the water.
local function isRockyWater(x: number, z: number, height: number): boolean
	return height > ROCK_LOWEST
		and height < ROCK_HIGHEST
		and Shape.distanceToRiver(x, z) < Config.river.wallDistance
		and Shape.distanceInland(x, z) > 0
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
			if isRockyWater(x, z, height) then
				if roll < ROCK_SHARE then
					table.insert(plants, {
						kind = "RiverRocks",
						x = x,
						-- Tall enough to stick out of the water.
						y = math.max(height, Config.seaLevel - 0.7),
						z = z,
						turn = turn,
						scale = scale,
						floats = true,
					})
					table.insert(plants, {
						kind = "Foam",
						x = x,
						y = Config.seaLevel + 0.05,
						z = z,
						turn = turn,
						scale = scale,
						floats = true,
					})
				end
				continue
			end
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
