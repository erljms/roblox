--!strict
-- The jagged shape of a flash of lightning, as short straight lines.

export type Point = { x: number, y: number, z: number }
export type Line = { from: Point, to: Point, width: number }

local Bolt = {}

local STEPS = 9
local WIDTH = 1.5
-- Sideways, as a share of the height.
local JAG = 0.09
-- Which steps of the bolt a branch leaves from, and how many lines each branch has.
local BRANCHES = { 3, 5, 6 }
local BRANCH_STEPS = 3

-- Every bolt has this many lines.
Bolt.LINES = STEPS + #BRANCHES * BRANCH_STEPS

-- From the ground at `bottom` up to `height` above it. `random` gives numbers from 0 to 1.
function Bolt.lines(bottom: Point, height: number, random: () -> number): { Line }
	local function side(): number
		return (random() * 2 - 1) * JAG * height
	end

	local points: { Point } = {}
	for step = 0, STEPS do
		local isGround = step == STEPS
		points[step + 1] = {
			x = bottom.x + (if isGround then 0 else side()),
			y = bottom.y + height * (1 - step / STEPS),
			z = bottom.z + (if isGround then 0 else side()),
		}
	end
	local lines: { Line } = {}
	for step = 1, STEPS do
		-- Thinner toward the ground.
		local width = WIDTH * (1 - 0.5 * step / STEPS)
		table.insert(lines, { from = points[step], to = points[step + 1], width = width })
	end
	for _, start in BRANCHES do
		local from = points[start]
		local awayX, awayZ = side() * 1.5, side() * 1.5
		for step = 1, BRANCH_STEPS do
			local to = {
				x = from.x + awayX + side() * 0.4,
				y = from.y - height / STEPS * 0.8,
				z = from.z + awayZ + side() * 0.4,
			}
			table.insert(lines, { from = from, to = to, width = WIDTH * 0.35 / step })
			from = to
		end
	end
	return lines
end

return Bolt
