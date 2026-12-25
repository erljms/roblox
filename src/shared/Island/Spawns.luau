--!strict
-- Where players arrive: groups of places spread along the beach. The places in one group are next to
-- each other in the list, so a team can take one group.

local Config = require("../Config/Island")
local Shape = require("./Shape")

export type Spawn = { x: number, y: number, z: number, facingX: number, facingZ: number }

local Spawns = {}

local ANGLE_STEPS = 720

local savedCenters: { Config.Place }? = nil

-- The point on the beach in one direction from the middle of the island.
local function beachPoint(angle: number): Config.Place
	local directionX, directionZ = math.cos(angle), math.sin(angle)
	local near, far = 0, Config.coast.radius + Config.coast.wobble * 2
	-- Halves the gap until it finds the right distance from the shore.
	for _ = 1, 20 do
		local middle = (near + far) / 2
		local inland = Shape.distanceInland(directionX * middle, directionZ * middle)
		if inland > Config.spawns.distanceInland then
			near = middle
		else
			far = middle
		end
	end
	return { x = directionX * near, z = directionZ * near }
end

function Spawns.groupCenters(): { Config.Place }
	if savedCenters then
		return savedCenters
	end

	local usable: { Config.Place } = {}
	for step = 0, ANGLE_STEPS - 1 do
		local point = beachPoint(step / ANGLE_STEPS * 2 * math.pi)
		if Shape.distanceToRiver(point.x, point.z) > Config.spawns.minDistanceToRiver then
			table.insert(usable, point)
		end
	end

	local centers: { Config.Place } = {}
	for group = 0, Config.spawns.groups - 1 do
		table.insert(centers, usable[math.floor(group * #usable / Config.spawns.groups) + 1])
	end
	savedCenters = centers
	return centers
end

function Spawns.all(): { Spawn }
	local spawns: { Spawn } = {}
	for _, center in Spawns.groupCenters() do
		for place = 1, Config.spawns.perGroup do
			local angle = place / Config.spawns.perGroup * 2 * math.pi
			local x = center.x + math.cos(angle) * Config.spawns.groupRadius
			local z = center.z + math.sin(angle) * Config.spawns.groupRadius
			local length = math.sqrt(x * x + z * z)
			table.insert(spawns, {
				x = x,
				y = Shape.heightAt(x, z) + Config.spawns.heightAboveGround,
				z = z,
				-- Everyone looks inland.
				facingX = -x / length,
				facingZ = -z / length,
			})
		end
	end
	return spawns
end

return Spawns
