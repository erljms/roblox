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
local PATCH_EDGE = 0.38
-- How full a flower patch is.
local FLOWER_SHARE = 0.06

-- What grows on each kind of ground, and how likely it is at each place that is tried. The rest stays bare.
type Mix = { { kind: string, share: number } }
local MEADOW: Mix = {
	{ kind = "Tuft", share = 0.13 },
	{ kind = "BroadLeaf", share = 0.07 },
	{ kind = "LeafClump", share = 0.06 },
	{ kind = "RoundLeaf", share = 0.05 },
	{ kind = "Fern", share = 0.03 },
	{ kind = "Bush", share = 0.025 },
	{ kind = "GrassRock", share = 0.008 },
	{ kind = "MossSlab", share = 0.008 },
	{ kind = "MossRock", share = 0.008 },
	{ kind = "Pebbles", share = 0.015 },
}
-- The forest floor is mostly bare, so the trees stand out.
local FOREST: Mix = {
	{ kind = "Fern", share = 0.05 },
	{ kind = "RoundLeaf", share = 0.03 },
	{ kind = "LeafClump", share = 0.03 },
	{ kind = "Tuft", share = 0.03 },
	{ kind = "Bush", share = 0.02 },
	{ kind = "MossRock", share = 0.01 },
}
local RIVER_BANK: Mix = {
	{ kind = "Gumamela", share = 0.12 },
	{ kind = "Buttercups", share = 0.02 },
	{ kind = "Reeds", share = 0.15 },
	{ kind = "Tuft", share = 0.2 },
	{ kind = "BroadLeaf", share = 0.1 },
	{ kind = "LeafClump", share = 0.1 },
	{ kind = "MossSlab", share = 0.02 },
}
-- The mountain top has more grass than other places, with a few flowers in it. It gets the second list on
-- top of the first.
local PEAK: Mix = {
	{ kind = "Tuft", share = 0.26 },
	{ kind = "BroadLeaf", share = 0.08 },
	{ kind = "LeafClump", share = 0.08 },
	{ kind = "RoundLeaf", share = 0.04 },
	{ kind = "Fern", share = 0.04 },
	{ kind = "Bush", share = 0.02 },
	{ kind = "MossRock", share = 0.01 },
	{ kind = "Everlasting", share = 0.03 },
	{ kind = "Daisies", share = 0.025 },
	{ kind = "Buttercups", share = 0.02 },
	{ kind = "Milflores", share = 0.015 },
}
local PEAK_EXTRA: Mix = { { kind = "Tuft", share = 0.26 }, { kind = "LeafClump", share = 0.08 } }
-- Old places: around the ruins and the store, and along the edges of the path to the cave.
local ROCKY: Mix = {
	{ kind = "GrassRock", share = 0.07 },
	{ kind = "MossSlab", share = 0.09 },
	{ kind = "MossRock", share = 0.09 },
	{ kind = "Pebbles", share = 0.12 },
	{ kind = "Tuft", share = 0.15 },
	{ kind = "BroadLeaf", share = 0.06 },
}
local RUIN_ROCKS = 22
local SHOP_ROCKS = 24
-- Rocks beside the cave path start and end this many path widths from its middle.
local PATH_ROCKS = { 1, 1.7 }
local REED_DISTANCE = 32
-- River banks have their own plants this close to the middle of the river.
local BANK_DISTANCE = 46
-- Rocks stand where the river's bed is between these heights, along both sides.
local ROCK_LOWEST, ROCK_HIGHEST = -4, 0.3
local ROCK_SHARE = 0.55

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

local function pickFrom(mix: Mix, roll: number): string?
	for _, choice in mix do
		roll -= choice.share
		if roll < 0 then
			return choice.kind
		end
	end
	return nil
end

local function isRocky(x: number, z: number): boolean
	for _, ruin in Config.ruins do
		if Shape.distance(x, z, ruin.x, ruin.z) < RUIN_ROCKS then
			return true
		end
	end
	if Shape.distance(x, z, Config.shop.x, Config.shop.z) < SHOP_ROCKS then
		return true
	end
	local widths = Shape.distanceToPath(Config.cave.trail, x, z) / Config.cave.trailWidth
	return widths > PATH_ROCKS[1] and widths < PATH_ROCKS[2]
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
		-- Only flat pebbles, because players walk here.
		local onTrail = Shape.distanceToPath(Config.cave.trail, x, z) < Config.cave.trailWidth
		return if onTrail and roll < 0.25 then "Pebbles" else nil
	elseif material ~= "Grass" and material ~= "LeafyGrass" then
		-- Bare soil has to stay bare, because it warns players about landslides.
		return nil
	end

	if isRocky(x, z) then
		return pickFrom(ROCKY, roll)
	end

	local forest = Config.pineForest
	if height > Config.lowMaxY and Shape.distance(x, z, forest.x, forest.z) < forest.radius then
		return pickFrom(FOREST, roll)
	end

	if height < Config.lowMaxY and Shape.distanceToRiver(x, z) < BANK_DISTANCE then
		return pickFrom(RIVER_BANK, roll)
	end

	if height >= Look.plants.peakY then
		return pickFrom(PEAK, roll)
	end

	local flower = flowerAt(x, z)
	if flower and roll < FLOWER_SHARE then
		return flower
	end
	return pickFrom(MEADOW, roll)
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

-- Grass between the other plants on the mountain top.
local function addPeakGrass(
	plants: { Plant },
	random: NumberStream.NextRandom,
	cellX: number,
	cellZ: number
)
	local size, tries = Look.plants.cellSize, Look.plants.triesPerSide
	if Shape.heightAt((cellX + 0.5) * size, (cellZ + 0.5) * size) < Look.plants.peakY then
		return
	end
	for i = 0, tries - 1 do
		for k = 0, tries - 1 do
			local x = cellX * size + (i + random()) * size / tries
			local z = cellZ * size + (k + random()) * size / tries
			local kind = pickFrom(PEAK_EXTRA, random())
			local turn, scale = random() * 2 * math.pi, 0.7 + random() * 0.5
			local height = Shape.heightAt(x, z)
			if
				kind
				and height >= Look.plants.peakY
				and Surface.materialAt(x, z, height, Shape.slopeAt(x, z)) == "Grass"
			then
				table.insert(
					plants,
					{ kind = kind, x = x, y = height, z = z, turn = turn, scale = scale }
				)
			end
		end
	end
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
	addPeakGrass(plants, random, cellX, cellZ)
	return plants
end

return Scenery
