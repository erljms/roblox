--!strict
-- Decides which corals, rocks and seaweed grow on the sea floor, and where animals can swim.

local Config = require("../Config/Island")
local Look = require("../Config/Scenery")
local SeaPlants = require("./SeaPlants")
local Shape = require("./Shape")
local Shipwreck = require("./Shipwreck")
local WaterScenery = require("./WaterScenery")

type Mix = { { kind: string, share: number } }

local SeaFloor = {}

-- What grows on a reef, and how likely it is at each place that is tried. The rest stays sand.
local REEF: Mix = {
	{ kind = "StagCoral", share = 0.07 },
	{ kind = "RoseCoral", share = 0.07 },
	{ kind = "FanCoral", share = 0.06 },
	{ kind = "FingerCoral", share = 0.055 },
	{ kind = "BrainCoral", share = 0.055 },
	{ kind = "TubeCoral", share = 0.035 },
	{ kind = "ChimneyCoral", share = 0.03 },
	{ kind = "ReefRock", share = 0.04 },
	{ kind = "SeaRock", share = 0.012 },
	{ kind = "Kelp", share = 0.05 },
	{ kind = "SeaGrass", share = 0.1 },
}
-- Between the reefs.
local SAND: Mix = {
	{ kind = "SeaGrass", share = 0.05 },
	{ kind = "Kelp", share = 0.015 },
	{ kind = "ReefRock", share = 0.004 },
}
-- Players wade here, so only soft grass grows.
local SHALLOWS: Mix = { { kind = "SeaGrass", share = 0.08 } }

-- How strong the reef is at a point. Above Config's `reefEdge`, it is one.
local function reefAt(x: number, z: number): number
	local size = Look.sea.reefSize
	return math.noise(x / size + 0.4, z / size + 0.4, 5.3)
end

function SeaFloor.isReef(x: number, z: number): boolean
	return Shape.distanceInland(x, z) < -Look.sea.reefStart
		and SeaFloor.isOpen(x, z)
		and reefAt(x, z) > Look.sea.reefEdge
end

-- True in the sea, away from the shipwreck, the river's mouth and the walls around the map.
function SeaFloor.isOpen(x: number, z: number): boolean
	return Shape.distanceInland(x, z) < 0
		and math.max(math.abs(x), math.abs(z)) < Config.terrain.wallDistance - Look.sea.edgeGap
		and Shape.distanceToRiver(x, z) > Look.sea.riverGap
		and not Shipwreck.isNear(x, z)
end

-- Adds what grows at one place in the sea. `roll` is a random number from 0 to 1.
function SeaFloor.add(
	plants: { WaterScenery.Plant },
	x: number,
	z: number,
	height: number,
	roll: number,
	turn: number,
	scale: number
)
	local depth = Config.seaLevel - height
	if depth < Look.sea.shallowest or not SeaFloor.isOpen(x, z) then
		return
	end
	local mix = SAND
	if Shape.distanceInland(x, z) > -Look.sea.reefStart then
		mix = SHALLOWS
	elseif reefAt(x, z) > Look.sea.reefEdge then
		mix = REEF
	end
	for _, choice in mix do
		roll -= choice.share
		if roll < 0 then
			-- Kelp reaches for the light, so it is longer in deep water.
			local wanted = if choice.kind == "Kelp" then scale * Look.sea.kelpScale else scale
			local most = (depth - Look.sea.underSurface) / SeaPlants.heights[choice.kind]
			table.insert(plants, {
				kind = choice.kind,
				x = x,
				y = height,
				z = z,
				turn = turn,
				scale = math.min(wanted, most),
			})
			return
		end
	end
end

-- The nearest place to a point where a player can look at a reef.
function SeaFloor.findReef(x: number, z: number): (number, number)
	local bestX, bestZ, best = x, z, -math.huge
	for stepX = -30, 30 do
		for stepZ = -30, 30 do
			local atX, atZ = x + stepX * 10, z + stepZ * 10
			local inland = Shape.distanceInland(atX, atZ)
			if inland < -50 and inland > -75 and SeaFloor.isReef(atX, atZ) then
				local score = reefAt(atX, atZ) - Shape.distance(x, z, atX, atZ) / 1500
				if score > best then
					bestX, bestZ, best = atX, atZ, score
				end
			end
		end
	end
	return bestX, bestZ
end

return SeaFloor
