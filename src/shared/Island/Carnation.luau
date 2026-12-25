--!strict
-- The island's rarest flower: how it looks, and where it can stand. It is only for looks.

local Config = require("../Config/Island")
local Look = require("../Config/Scenery")
local CarnationShape = require("./CarnationShape")
local NumberStream = require("./NumberStream")
local Scenery = require("./Scenery")
local Shape = require("./Shape")
local Surface = require("./Surface")

export type Spot = { x: number, y: number, z: number }

local Carnation = {}

local TRIES = 2000

Carnation.model = CarnationShape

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
