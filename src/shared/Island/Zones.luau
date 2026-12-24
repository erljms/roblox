--!strict
-- Which area a point belongs to, and where building is allowed.

local Config = require("../Config/Island")
local Cave = require("./Cave")
local Shape = require("./Shape")
local Spawns = require("./Spawns")

local Zones = {}

-- Goes by the ground, not by how high the point is, so a house on tall posts in the low ground is still
-- in the low ground. The sea is Low.
function Zones.areaAt(x: number, z: number): "Low" | "Hills" | "Bundok"
	local height = Shape.heightAt(x, z)
	if height >= Config.bundokMinY then
		return "Bundok"
	elseif height > Config.lowMaxY then
		return "Hills"
	end
	return "Low"
end

function Zones.canBuildAt(x: number, y: number, z: number): boolean
	-- The river and sea.
	if Shape.heightAt(x, z) < Config.seaLevel then
		return false
	end
	if Shape.distance(x, z, Config.shop.x, Config.shop.z) < Config.shop.noBuildRadius then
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
