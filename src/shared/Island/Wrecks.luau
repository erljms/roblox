--!strict
-- Where the wrecked boats lie: one beside each group of spawns.

local Config = require("../Config/Island")
local Shape = require("./Shape")
local Spawns = require("./Spawns")
local WreckShape = require("./WreckShape")

-- The bow points along bowX, bowZ.
export type Wreck = { x: number, z: number, bowX: number, bowZ: number }

local Wrecks = {}

function Wrecks.all(): { Wreck }
	local rule = Config.wrecks
	local wrecks: { Wreck } = {}
	for index, center in Spawns.groupCenters() do
		local length = math.sqrt(center.x ^ 2 + center.z ^ 2)
		local inX, inZ = -center.x / length, -center.z / length
		-- Neighbors lie on different sides and at different angles, so they don't look copied.
		local side = if index % 2 == 0 then 1 else -1
		local turn = math.rad((index * 0.618034 % 1 * 2 - 1) * rule.turn)
		table.insert(wrecks, {
			x = center.x + inX * rule.inland - inZ * rule.aside * side,
			z = center.z + inZ * rule.inland + inX * rule.aside * side,
			bowX = inX * math.cos(turn) - inZ * math.sin(turn),
			bowZ = inZ * math.cos(turn) + inX * math.sin(turn),
		})
	end
	return wrecks
end

-- The corners of the hull on the ground.
function Wrecks.corners(wreck: Wreck): { Config.Place }
	local corners: { Config.Place } = {}
	for _, along in { -1, 0, 1 } do
		for _, across in { -1, 1 } do
			local forward = along * WreckShape.halfLength
			local right = across * WreckShape.halfWidth
			table.insert(corners, {
				x = wreck.x + wreck.bowX * forward - wreck.bowZ * right,
				z = wreck.z + wreck.bowZ * forward + wreck.bowX * right,
			})
		end
	end
	return corners
end

-- Heights of the ground at the bow, the stern and both sides, so the boat can lie flat on the beach.
function Wrecks.groundUnder(
	wreck: Wreck
): { bow: number, stern: number, left: number, right: number }
	local function at(forward: number, right: number): number
		return Shape.heightAt(
			wreck.x + wreck.bowX * forward - wreck.bowZ * right,
			wreck.z + wreck.bowZ * forward + wreck.bowX * right
		)
	end
	return { bow = at(8, 0), stern = at(-8, 0), left = at(0, -5), right = at(0, 5) }
end

return Wrecks
