--!strict
-- Which area a point belongs to, and where building is allowed.

local Config = require("../Config/Island")
local Cave = require("./Cave")
local Shape = require("./Shape")
local Shipwreck = require("./Shipwreck")
local SirenTower = require("./SirenTower")
local Spawns = require("./Spawns")

local Zones = {}

-- Goes by the ground, not by how high the point is, so a house on tall posts in the low ground is still
-- in the low ground. The sea is Low. `y` only matters beside the river, where rock sticks out over the
-- bank: without it, the answer is for the top of that rock.
function Zones.areaAt(x: number, z: number, y: number?): "Low" | "Hills" | "Bundok"
	if y and Shape.isInGorge(x, y, z) then
		return "Low"
	end
	local height = Shape.heightAt(x, z)
	if height >= Config.bundokMinY then
		return "Bundok"
	elseif height > Config.lowMaxY then
		return "Hills"
	end
	return "Low"
end

function Zones.canBuildAt(x: number, y: number, z: number): boolean
	-- The river, stream and sea.
	local height = Shape.heightAt(x, z)
	if height < Shape.waterLevelAt(x, z, height) then
		return false
	end
	local pool = Config.river.path[1]
	if Shape.distance(x, z, pool.x, pool.z) < Config.waterfall.noBuildRadius then
		return false
	end
	-- The rock over the river bank would be a free roof.
	if Shape.isInGorge(x, y, z) then
		return false
	end
	-- Nobody may wall off the entrance of the cave.
	local yard = Config.cave.yard
	if Shape.distanceToPath(yard.path, x, z) < yard.noBuildDistance then
		return false
	end
	if Shape.distance(x, z, Config.shop.x, Config.shop.z) < Config.shop.noBuildRadius then
		return false
	end
	local trail = Config.shop.trail
	local hiding = trail[#trail]
	if
		Shape.distanceToPath(trail, x, z) < Config.shop.trailNoBuild
		or Shape.distance(x, z, hiding.x, hiding.z) < Config.shop.hideNoBuild
	then
		return false
	end
	if Shipwreck.isNear(x, z) or SirenTower.isNear(x, z) then
		return false
	end
	for _, center in Spawns.groupCenters() do
		if Shape.distance(x, z, center.x, center.z) < Config.spawns.noBuildRadius then
			return false
		end
	end
	return Cave.distanceTo(x, y, z) >= Config.cave.noBuildDistance
end

return Zones
