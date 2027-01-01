--!strict
-- Where everything in the lobby's covered court goes, as plain numbers in studs. The floor is at height 0, and players
-- arrive in the middle, looking to -z.

export type Spot = { x: number, z: number, size: number }

local CourtPlan = {
	halfWidth = 86,
	back = -80,
	front = 36,
	-- How far the concrete under the floor reaches past it.
	slabEdge = 4,

	padSize = 18,
	padSpacing = 28,
	-- How far the circles are from where players arrive.
	padDistance = 45,

	eavesY = 24,
	ridgeY = 37,
	-- How far the roof reaches past the floor.
	overhang = 6,

	-- The tents, along the back.
	tentXs = { -70, -50, 50, 70 },
	tentZ = -69,
}

local TREES = 70
local TERRAIN_BLOCK = 4
-- From the edge of the floor to the nearest and the farthest tree.
local TREE_NEAR, TREE_FAR = 22, 150

function CourtPlan.padX(index: number, count: number): number
	return (index - (count + 1) / 2) * CourtPlan.padSpacing
end

-- `room` is how far from the edge it has to be. Below 0 it may be that far outside.
function CourtPlan.isInside(x: number, z: number, room: number): boolean
	return math.abs(x) <= CourtPlan.halfWidth - room
		and z >= CourtPlan.back + room
		and z <= CourtPlan.front - room
end

-- The ground that must not be grass. Its blades can be tall enough to come up through the floor, and how tall is a
-- setting of the place in Roblox, not of this code. It lines up with the terrain's blocks.
function CourtPlan.bareGround(): { left: number, right: number, back: number, front: number }
	local past = CourtPlan.slabEdge + TERRAIN_BLOCK
	local function down(edge: number): number
		return math.floor(edge / TERRAIN_BLOCK) * TERRAIN_BLOCK
	end
	return {
		left = down(-CourtPlan.halfWidth - past),
		right = -down(-CourtPlan.halfWidth - past),
		back = down(CourtPlan.back - past),
		front = -down(-CourtPlan.front - past),
	}
end

-- The curve of the roof from back to front, as { z, y }.
function CourtPlan.roof(strips: number): { { number } }
	local from = CourtPlan.back - CourtPlan.overhang
	local to = CourtPlan.front + CourtPlan.overhang
	local points = {}
	for index = 0, strips do
		local share = index / strips
		local rise = 4 * share * (1 - share) * (CourtPlan.ridgeY - CourtPlan.eavesY)
		table.insert(points, { from + (to - from) * share, CourtPlan.eavesY + rise })
	end
	return points
end

-- `random` gives numbers from 0 up to 1.
function CourtPlan.trees(random: () -> number): { Spot }
	local trees: { Spot } = {}
	while #trees < TREES do
		local x = (random() * 2 - 1) * (CourtPlan.halfWidth + TREE_FAR)
		local z = CourtPlan.back
			- TREE_FAR
			+ random() * (CourtPlan.front - CourtPlan.back + 2 * TREE_FAR)
		if not CourtPlan.isInside(x, z, -TREE_NEAR) then
			table.insert(trees, { x = x, z = z, size = 0.8 + random() * 0.8 })
		end
	end
	return trees
end

return CourtPlan
