--!strict
-- Finds the way around the tents, crates and logs of the shop camp, for the merchant and the dogs. Points are
-- { x, z } in the camp: see CampParts.

local CampShape = require("./CampShape")

export type Spot = { number }
export type Path = { Spot }

local CampPaths = {}

-- Corners to walk around, in the open parts of the camp.
local CORNERS: { Spot } = {
	{ -4.6, 5.5 },
	{ 5, 6.5 },
	{ 8.5, 8.5 },
	{ 5, 14.5 },
	{ -4.8, 15.6 },
	{ -9, 16.4 },
	{ -10.5, 6 },
	{ -14.5, 7.6 },
	{ -9.2, 21 },
	-- Around the bowls.
	{ -14.6, 13.4 },
	{ -17, 16 },
	{ -14.5, 20.8 },
}
-- How far apart the places on a line are that get checked.
local STEP = 0.25

function CampPaths.distance(a: Spot, b: Spot): number
	return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
end

local function mix(a: Spot, b: Spot, share: number): Spot
	return { a[1] + (b[1] - a[1]) * share, a[2] + (b[2] - a[2]) * share }
end

-- How far a place is from the nearest thing that stands in the open camp.
function CampPaths.room(spot: Spot): number
	local nearest = math.huge
	for _, name in CampShape.looks.Open.models do
		for _, block in CampShape.solids[name] or {} do
			local x, z = spot[1] - block.place[1], spot[2] - block.place[3]
			local turn = block.turn
			-- From the block's own sides.
			local side = math.abs(turn[1][1] * x + turn[3][1] * z) - block.size[1] / 2
			local front = math.abs(turn[1][3] * x + turn[3][3] * z) - block.size[3] / 2
			local away = math.sqrt(math.max(side, 0) ^ 2 + math.max(front, 0) ^ 2)
			nearest = math.min(nearest, away)
		end
	end
	return nearest
end

function CampPaths.isClear(a: Spot, b: Spot, room: number): boolean
	local steps = math.max(1, math.ceil(CampPaths.distance(a, b) / STEP))
	for index = 0, steps do
		if CampPaths.room(mix(a, b, index / steps)) < room then
			return false
		end
	end
	return true
end

-- The shortest way around everything. Straight through if there is none, so nobody ever gets stuck.
function CampPaths.find(from: Spot, to: Spot, room: number): Path
	local spots = { from }
	table.move(CORNERS, 1, #CORNERS, 2, spots)
	table.insert(spots, to)

	local cost, before, isDone = { [1] = 0 }, {}, {}
	while true do
		local current: number? = nil
		for index in spots do
			if
				cost[index]
				and not isDone[index]
				and (current == nil or cost[index] < cost[current])
			then
				current = index
			end
		end
		if current == nil then
			return { from, to }
		elseif current == #spots then
			break
		end
		isDone[current] = true
		for index, spot in spots do
			local total = cost[current] + CampPaths.distance(spots[current], spot)
			if
				not isDone[index]
				and total < (cost[index] or math.huge)
				and CampPaths.isClear(spots[current], spot, room)
			then
				cost[index], before[index] = total, current
			end
		end
	end

	local path: Path = {}
	local index: number? = #spots
	while index do
		table.insert(path, 1, spots[index])
		index = before[index]
	end
	return path
end

-- Straight along the places of `via`, and then the shortest way.
function CampPaths.through(from: Spot, via: Path, to: Spot, room: number): Path
	local path: Path = { from }
	table.move(via, 1, #via, 2, path)
	local rest = CampPaths.find(path[#path], to, room)
	return table.move(rest, 2, #rest, #path + 1, path)
end

function CampPaths.length(path: Path): number
	local total = 0
	for index = 2, #path do
		total += CampPaths.distance(path[index - 1], path[index])
	end
	return total
end

-- Where someone is after walking this far, and which way they walk, in degrees.
function CampPaths.along(path: Path, walked: number): (Spot, number)
	local left = math.max(walked, 0)
	local yaw = 0
	for index = 2, #path do
		local a, b = path[index - 1], path[index]
		local long = CampPaths.distance(a, b)
		if long > 0 then
			yaw = CampPaths.yaw(a, b)
			if left <= long then
				return mix(a, b, left / long), yaw
			end
		end
		left -= long
	end
	return path[#path], yaw
end

-- The way from one place to look at another. 0 is to the front of the camp.
function CampPaths.yaw(from: Spot, to: Spot): number
	return math.deg(math.atan2(to[1] - from[1], to[2] - from[2]))
end

return CampPaths
