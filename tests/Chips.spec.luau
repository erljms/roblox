-- Tests for how gathering looks: the bites out of trees and rocks, and the swings of the arm.

local ChipShapes = require("../src/shared/Resources/ChipShapes")
local Config = require("../src/shared/Config/Resources")
local Gathering = require("../src/shared/Resources/Gathering")
local PlantShapes = require("../src/shared/Island/PlantShapes")
local SpotShare = require("../src/shared/Resources/SpotShare")
local SwingPose = require("../src/shared/Resources/SwingPose")
local TreePlants = require("../src/shared/Island/TreePlants")

type Point = { x: number, y: number, z: number }

-- Turns two sides of a point by some degrees.
local function turn(a: number, b: number, degrees: number): (number, number)
	local cos, sin = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
	return a * cos - b * sin, a * sin + b * cos
end

-- Undoes how PlantModels places a piece.
local function isInside(piece: PlantShapes.Piece, point: Point): boolean
	local z, x = turn(point.z, point.x, -piece.yaw)
	local y
	y, z = turn(point.y - piece.y, z + piece.out, -piece.tilt)
	x, y = turn(x, y, -piece.roll)
	z, x = turn(z, x, -(piece.spin or 0))
	local size = piece.size
	if piece.shape == "Cylinder" then
		return math.abs(x) <= size[1] / 2 and y * y + z * z <= (size[2] / 2) ^ 2
	end
	return math.abs(x) <= size[1] / 2 and math.abs(y) <= size[2] / 2 and math.abs(z) <= size[3] / 2
end

local STEP = 0.15

local function pointsIn(model: PlantShapes.Model, top: number): { Point }
	local points: { Point } = {}
	for x = -3, 3, STEP do
		for y = 0, top, STEP do
			for z = -3, 3, STEP do
				local point = { x = x, y = y, z = z }
				for _, piece in model do
					if isInside(piece, point) then
						table.insert(points, point)
						break
					end
				end
			end
		end
	end
	return points
end

return {
	["every bite takes a visible piece, and something is left after the last one"] = function()
		for name, carving in ChipShapes.carvings do
			local points = pointsIn(carving.body, 4)
			local whole = #points
			for index, bite in carving.bites do
				local left: { Point } = {}
				for _, point in points do
					if not isInside(bite, point) then
						table.insert(left, point)
					end
				end
				local share = (#points - #left) / whole
				assert(share > 0.005, `bite {index} of {name} takes {share * 100}%`)
				points = left
			end
			assert(#points > 0.1 * whole and #points < 0.95 * whole, `{name}: {#points / whole}`)
		end
	end,

	["trees, rocks and plants can all be chipped"] = function()
		for look in TreePlants.trunks do
			local carving = assert(ChipShapes.carvings[look], look)
			assert(carving.rest and #carving.rest == #TreePlants.models[look] - 1, look)
			-- Only the wood is cut, so the leaves have to be in the rest.
			assert(carving.body[1].material == "Wood", look)
		end
		for kind in Config.spots do
			local isThere = kind == "Kahoy"
				or kind == "Fish"
				or ChipShapes.carvings[kind] ~= nil
				or ChipShapes.thinned[kind] ~= nil
			assert(isThere, kind)
			assert(kind == "Fish" or ChipShapes.colors[kind], `no chips for {kind}`)
		end
	end,

	["plants lose a part at every stage and keep something"] = function()
		for name, models in ChipShapes.thinned do
			local before = math.huge
			for stage, model in models do
				assert(#model > 0 and #model < before, `{name} {stage}`)
				before = #model
			end
		end
	end,

	["stages only go forward, from whole to nearly gone"] = function()
		for kind in Config.spots do
			for id = 1, 200 do
				local total = SpotShare.pieces(kind, id)
				assert(ChipShapes.stageFor(total, total, 9) == 0)
				local last = 0
				for left = total - 1, 1, -1 do
					local stage = ChipShapes.stageFor(left, total, 9)
					assert(stage >= math.max(last, 1) and stage <= 9, `{kind} {left} of {total}`)
					last = stage
				end
				assert(total == 1 or last == 9, `{kind} with {total}`)
			end
		end
	end,

	["every hit on a tree or rock changes how it looks"] = function()
		for kind, looks in { Kahoy = "Pine", Bato = "Bato", Iron = "Iron" } do
			local stages = #ChipShapes.carvings[looks].bites
			local most = 0
			local same, hits = 0, 0
			for id = 1, 300 do
				local total = SpotShare.pieces(kind, id)
				most = math.max(most, total)
				for left = total - 1, 2, -1 do
					hits += 1
					if
						ChipShapes.stageFor(left, total, stages)
						== ChipShapes.stageFor(left - 1, total, stages)
					then
						same += 1
					end
				end
			end
			assert(same / hits < 0.1, `{kind}: {same} of {hits} hits, most {most}`)
		end
	end,

	["trees are chopped sideways, and rocks from many sides"] = function()
		assert(Gathering.styleFor("Kahoy", "PalakolBasic") == "Chop")
		assert(Gathering.styleFor("Bato", "PalakolBasic") == "Mine")
		assert(Gathering.styleFor("Iron", "PikoIron") == "Mine")
		assert(Gathering.styleFor("Kogon", nil) == "Pick")
		for _, angle in Config.swing.styles.Chop.angles do
			assert(math.abs(angle) <= 15, "not sideways")
		end
		local mine = Config.swing.styles.Mine
		for number = 1, 20 do
			local change = SwingPose.angle(mine, number) - SwingPose.angle(mine, number + 1)
			assert(math.abs(change) >= 20, `swing {number} looks like the next`)
		end
	end,

	["a swing is raised, hits on time and lets the arm go again"] = function()
		local times = Config.swing
		for name, style in times.styles do
			local first = assert(SwingPose.at(style, 0))
			assert(first.share == 0 and first.isRaising, name)
			local hit = assert(SwingPose.at(style, times.hitSeconds))
			assert(hit.arm == style.hit.arm and hit.body == style.hit.body and hit.share == 1, name)
			local late = assert(SwingPose.at(style, times.restSeconds - 0.01))
			assert(late.share < 0.05, name)
			assert(SwingPose.at(style, times.restSeconds) == nil, name)
		end
	end,

	["the cooldown ring fills up dot by dot, and is full exactly when the wait is over"] = function()
		local dots = Config.swing.ring.dots
		for dot = 1, dots do
			assert(
				SwingPose.dotFilled(0, dot, dots) == 0 and SwingPose.dotFilled(1, dot, dots) == 1
			)
			assert(SwingPose.dotFilled((dot - 0.5) / dots, dot, dots) - 0.5 < 1e-6)
			assert(dot == dots or SwingPose.dotFilled(dot / dots, dot + 1, dots) < 1e-6)
		end
	end,

	["even the fastest tool hits before the next swing"] = function()
		for kind, rule in Config.spots do
			for _, tool in rule.tools or {} do
				assert(tool.seconds > Config.swing.stuckSeconds, `{kind} {tool.item}`)
			end
			assert((rule.handSeconds or 1) > Config.swing.stuckSeconds, kind)
		end
	end,
}
