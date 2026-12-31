--!strict
-- The island's rarest flower: how it looks, and where it can stand. Phase 3 lets players pick
-- it, in RareFind.

local Config = require("../Config/Island")
local Look = require("../Config/Scenery")
local CarnationShape = require("./CarnationShape")
local NumberStream = require("./NumberStream")
local Scenery = require("./Scenery")
local Shape = require("./Shape")
local SirenTower = require("./SirenTower")
local Surface = require("./Surface")

export type Spot = { x: number, y: number, z: number }

local Carnation = {}

local TRIES = 2000

Carnation.model = CarnationShape
-- The tag of the flower in the world. Picking finds it by this.
Carnation.tag = "RareFlower"

-- `roll` is a random number from 0 to 1, drawn once per match.
function Carnation.appears(roll: number): boolean
	return roll < Look.carnation.chance
end

-- Whether no tree, rock or plant is within `gap` studs.
function Carnation.isFree(x: number, z: number, taken: { Spot }, gap: number): boolean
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

-- Gentle, dry grass, where players can get to it.
function Carnation.canStandAt(x: number, z: number): boolean
	local field, shop = Config.strawberryField, Config.shop
	local y, slope = Shape.heightAt(x, z), Shape.slopeAt(x, z)
	if slope > Look.carnation.steepest or y < Shape.waterLevelAt(x, z, y) + 1 then
		return false
	end
	local soil = Surface.materialAt(x, z, y, slope)
	return (soil == "Grass" or soil == "LeafyGrass")
		and Shape.distance(x, z, field.x, field.z) > field.radius
		and Shape.distance(x, z, shop.x, shop.z) > Look.plants.clearOfShop
		and not SirenTower.isFenced(x, z)
end

-- A place where it can stand. `taken` holds the trees and rocks it must not stand in.
function Carnation.pickSpot(seed: number, taken: { Spot }): Spot?
	local random = NumberStream.new(seed)
	for _ = 1, TRIES do
		local x = (random() * 2 - 1) * Config.coast.radius
		local z = (random() * 2 - 1) * Config.coast.radius
		if
			Carnation.canStandAt(x, z) and Carnation.isFree(x, z, taken, Look.carnation.clearance)
		then
			return { x = x, y = Shape.heightAt(x, z), z = z }
		end
	end
	return nil
end

return Carnation
