-- Tests for the island's plants in src/shared/Island/Scenery and Plants.

local Config = require("../src/shared/Config/Island")
local Look = require("../src/shared/Config/Scenery")
local Plants = require("../src/shared/Island/Plants")
local Scenery = require("../src/shared/Island/Scenery")
local Shape = require("../src/shared/Island/Shape")
local Surface = require("../src/shared/Island/Surface")

local REACH = math.ceil((Config.coast.radius + 40) / Look.plants.cellSize)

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
			local x, z = plant.x, plant.z
			local where = `{plant.kind} at {x}, {z}`
			assert(plant.y > Shape.waterLevelAt(x, z, plant.y), `{where} is under water`)
			local soil = Surface.materialAt(x, z, plant.y, Shape.slopeAt(x, z))
			assert(soil ~= "Mud" and soil ~= "Ground", `{where} is on {soil}`)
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

	["there are never too many plants on a screen"] = function()
		local fullest = 0
		for cellX = -REACH, REACH do
			for cellZ = -REACH, REACH do
				fullest = math.max(fullest, #Scenery.plantsIn(cellX, cellZ))
			end
		end
		local function most(distance: number): number
			return fullest * math.pi * (distance / Look.plants.cellSize + 1) ^ 2
		end
		assert(most(Look.plants.distance) < 3500, `{most(Look.plants.distance)} on a computer`)
		assert(
			most(Look.plants.phoneDistance) < 1300,
			`{most(Look.plants.phoneDistance)} on a phone`
		)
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
}
