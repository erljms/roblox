--!strict
-- The island's rarest flower: how it looks, and where it can stand. It is only for looks.

local Config = require("../Config/Island")
local Look = require("../Config/Scenery")
local NumberStream = require("./NumberStream")
local PlantShapes = require("./PlantShapes")
local Scenery = require("./Scenery")
local Shape = require("./Shape")
local Surface = require("./Surface")

export type Spot = { x: number, y: number, z: number }

local Carnation = {}

local STEM = { 104, 142, 104 }
local CUP = { 122, 152, 74 }
local DEEP_RED = { 164, 24, 40 }
local RED = { 214, 46, 58 }
local PINK = { 242, 146, 156 }
local PALE_PINK = { 252, 200, 200 }

local HEIGHT = 2.5
local TRIES = 2000

local function makeModel(): PlantShapes.Model
	local piece = PlantShapes.piece
	local model: PlantShapes.Model = {
		piece("Block", { 0.13, HEIGHT, 0.13 }, STEM, HEIGHT / 2),
		PlantShapes.pole(0.36, 0.5, CUP, HEIGHT - 0.35),
	}
	for index = 1, 7 do
		PlantShapes.leaf(model, index * 51, 1.5, 0.15, 58, 46, STEM, STEM)
	end
	-- Rings of small tilted petals. Their corners make the ruffled edge.
	-- { amount, out, height, size, tilt, color, edge color }
	local rings: { { any } } = {
		{ 11, 0.5, 0.2, 0.42, 8, RED, PALE_PINK },
		{ 10, 0.42, 0.33, 0.4, 28, DEEP_RED, PINK },
		{ 8, 0.28, 0.45, 0.36, 48, RED, PALE_PINK },
		{ 5, 0.13, 0.54, 0.32, 68, DEEP_RED, PINK },
	}
	for ringIndex, ring in rings do
		for index = 1, ring[1] do
			local yaw = index / ring[1] * 360 + ringIndex * 19
			local tilt = ring[5] + index % 2 * 10
			local size = ring[4]
			local petal =
				piece("Block", { size, 0.07, size }, ring[6], HEIGHT + ring[3], ring[2], yaw, tilt)
			petal.spin = 45
			local edge = piece(
				"Block",
				{ size * 0.62, 0.06, size * 0.62 },
				ring[7],
				HEIGHT + ring[3] + math.sin(math.rad(tilt)) * size * 0.42,
				ring[2] + math.cos(math.rad(tilt)) * size * 0.42,
				yaw,
				tilt
			)
			edge.spin = 45
			table.insert(model, petal)
			table.insert(model, edge)
		end
	end
	return model
end

Carnation.model = makeModel()

-- `roll` is a random number from 0 to 1, drawn once per match.
function Carnation.appears(roll: number): boolean
	return roll < Look.carnation.chance
end

local function isFree(x: number, z: number, taken: { Spot }): boolean
	local gap = Look.carnation.clearance
	for _, spot in taken do
		if Shape.distance(x, z, spot.x, spot.z) < gap then
			return false
		end
	end
	local cellX, cellZ = Scenery.cellAt(x, z)
	for nearX = cellX - 1, cellX + 1 do
		for nearZ = cellZ - 1, cellZ + 1 do
			for _, plant in Scenery.plantsIn(nearX, nearZ) do
				if Shape.distance(x, z, plant.x, plant.z) < gap then
					return false
				end
			end
		end
	end
	return true
end

-- A place on gentle, dry grass. `taken` holds the trees and rocks it must not stand in.
function Carnation.pickSpot(seed: number, taken: { Spot }): Spot?
	local random = NumberStream.new(seed)
	local field, shop = Config.strawberryField, Config.shop
	for _ = 1, TRIES do
		local x = (random() * 2 - 1) * Config.coast.radius
		local z = (random() * 2 - 1) * Config.coast.radius
		local y, slope = Shape.heightAt(x, z), Shape.slopeAt(x, z)
		if slope > Look.carnation.steepest or y < Shape.waterLevelAt(x, z, y) + 1 then
			continue
		end
		local soil = Surface.materialAt(x, z, y, slope)
		if
			(soil == "Grass" or soil == "LeafyGrass")
			and Shape.distance(x, z, field.x, field.z) > field.radius
			and Shape.distance(x, z, shop.x, shop.z) > Look.plants.clearOfShop
			and isFree(x, z, taken)
		then
			return { x = x, y = y, z = z }
		end
	end
	return nil
end

return Carnation
