--!strict
-- Where the pieces of a house go. Every house has its own grid of 8-stud squares, turned with the house.
-- Plain math, so the server, the preview and the tests agree.
--
-- Storeys 1 to 3 are the rooms. Storey 0 is under the house, for posts and the ladder. Turns count quarter
-- turns, and a roof with turn 4 is flat.

local Config = require("../Config/Building")

export type Kind = "Post" | "Floor" | "Wall" | "Window" | "Door" | "Stairs" | "Roof" | "Baul"
-- The edge on the low-x or low-z side of a square.
export type Side = "X" | "Z"
export type Slot = {
	kind: Kind,
	x: number,
	z: number,
	storey: number,
	side: Side?,
	turn: number?,
}
-- For a house, y is the top of its first floor. `turn` is in degrees, the way CFrame.Angles turns.
export type HousePlace = { x: number, y: number, z: number, turn: number }

type Rule = { lowest: number, highest: number, hasSide: boolean?, turns: number? }

local Grid = {}

local SQUARE = Config.square
local STOREY = Config.storey
local HALF = SQUARE / 2
-- From the edge of the floor to the middle of the ladder.
local LADDER_OFFSET = 1

local RULES: { [string]: Rule } = {
	Post = { lowest = 0, highest = Config.maxStoreys },
	Floor = { lowest = 1, highest = Config.maxStoreys },
	Wall = { lowest = 1, highest = Config.maxStoreys, hasSide = true },
	Window = { lowest = 1, highest = Config.maxStoreys, hasSide = true },
	Door = { lowest = 1, highest = Config.maxStoreys, hasSide = true },
	Stairs = { lowest = 0, highest = Config.maxStoreys - 1, turns = 4 },
	Roof = { lowest = 1, highest = Config.maxStoreys, turns = 5 },
	Baul = { lowest = 1, highest = Config.maxStoreys, turns = 4 },
}

-- The square a quarter turn points at. The same way CFrame.Angles turns -Z.
local DIRECTIONS = { { 0, -1 }, { -1, 0 }, { 0, 1 }, { 1, 0 } }

function Grid.direction(turn: number): (number, number)
	local direction = DIRECTIONS[turn % 4 + 1]
	return direction[1], direction[2]
end

function Grid.isLadder(slot: Slot): boolean
	return slot.kind == "Stairs" and slot.storey == 0
end

function Grid.isWall(kind: string): boolean
	return kind == "Wall" or kind == "Window" or kind == "Door"
end

-- Rounding a small negative number gives -0. It equals 0, but a key would say "-0" and be another place.
local function withoutMinusZero(value: number): number
	return if value == 0 then 0 else value
end

local function squareOf(distance: number): number
	return withoutMinusZero(math.round(distance / SQUARE))
end

function Grid.floorKey(x: number, z: number, storey: number): string
	return `F:{x}:{z}:{storey}`
end

function Grid.edgeKey(x: number, z: number, storey: number, side: Side): string
	return `W:{x}:{z}:{storey}:{side}`
end

function Grid.postKey(x: number, z: number, storey: number): string
	return `P:{x}:{z}:{storey}`
end

function Grid.stairsKey(x: number, z: number, storey: number): string
	return `S:{x}:{z}:{storey}`
end

-- Two pieces with the same key can't both exist.
function Grid.key(slot: Slot): string
	local kind = slot.kind
	if kind == "Floor" then
		return Grid.floorKey(slot.x, slot.z, slot.storey)
	elseif kind == "Roof" then
		-- A roof is where the next floor would be.
		return Grid.floorKey(slot.x, slot.z, slot.storey + 1)
	elseif kind == "Post" then
		return Grid.postKey(slot.x, slot.z, slot.storey)
	elseif Grid.isWall(kind) then
		return Grid.edgeKey(slot.x, slot.z, slot.storey, slot.side or "X")
	elseif Grid.isLadder(slot) then
		return `L:{slot.x}:{slot.z}:{slot.turn or 0}`
	elseif kind == "Stairs" then
		return Grid.stairsKey(slot.x, slot.z, slot.storey)
	end
	return `B:{slot.x}:{slot.z}:{slot.storey}`
end

-- Every key a piece takes up, its own included. No other piece may have or take any of them.
function Grid.claims(slot: Slot): { string }
	local keys = { Grid.key(slot) }
	if Grid.isLadder(slot) then
		local alongX, alongZ = Grid.direction(slot.turn or 0)
		table.insert(keys, Grid.floorKey(slot.x + alongX, slot.z + alongZ, 1))
	elseif slot.kind == "Stairs" then
		table.insert(keys, Grid.floorKey(slot.x, slot.z, slot.storey + 1))
		table.insert(keys, `B:{slot.x}:{slot.z}:{slot.storey}`)
	end
	return keys
end

local function isWhole(value: any, lowest: number, highest: number): boolean
	return type(value) == "number" and value % 1 == 0 and value >= lowest and value <= highest
end

function Grid.isValid(slot: Slot): boolean
	local rule = if type(slot.kind) == "string" then RULES[slot.kind] else nil
	if rule == nil then
		return false
	end
	local far = Config.maxSquares
	if not isWhole(slot.x, -far, far) or not isWhole(slot.z, -far, far) then
		return false
	end
	if not isWhole(slot.storey, rule.lowest, rule.highest) then
		return false
	end
	if rule.hasSide and slot.side ~= "X" and slot.side ~= "Z" then
		return false
	end
	return rule.turns == nil or isWhole(slot.turn, 0, rule.turns - 1)
end

-- A clean copy of what a client sent, or nil if it isn't a slot.
function Grid.fromClient(value: any): Slot?
	if type(value) ~= "table" or not Grid.isValid(value) then
		return nil
	end
	local rule = RULES[value.kind]
	return {
		kind = value.kind,
		x = withoutMinusZero(value.x),
		z = withoutMinusZero(value.z),
		storey = withoutMinusZero(value.storey),
		side = if rule.hasSide then value.side else nil,
		turn = if rule.turns then withoutMinusZero(value.turn) else nil,
	}
end

-- A point of the house's grid, in the world.
function Grid.pointToWorld(house: HousePlace, x: number, z: number): (number, number)
	local angle = math.rad(house.turn)
	local cos, sin = math.cos(angle), math.sin(angle)
	return house.x + x * cos + z * sin, house.z - x * sin + z * cos
end

function Grid.pointToHouse(house: HousePlace, x: number, z: number): (number, number)
	local angle = math.rad(house.turn)
	local cos, sin = math.cos(angle), math.sin(angle)
	local fromX, fromZ = x - house.x, z - house.z
	return fromX * cos - fromZ * sin, fromX * sin + fromZ * cos
end

-- The square and storey a point in the world is in.
function Grid.cellAt(house: HousePlace, x: number, y: number, z: number): (number, number, number)
	local localX, localZ = Grid.pointToHouse(house, x, z)
	return squareOf(localX), squareOf(localZ), math.floor((y - house.y) / STOREY) + 1
end

-- The middle of a piece. A post under the house and a ladder reach down to the ground, which this doesn't
-- know, so for those it is their top, under the first floor.
function Grid.toWorld(house: HousePlace, slot: Slot): HousePlace
	local x, z = slot.x * SQUARE, slot.z * SQUARE
	local y = (slot.storey - 1) * STOREY
	local turn = (slot.turn or 0) * 90
	local kind = slot.kind

	if kind == "Post" then
		x -= HALF
		z -= HALF
		y += Config.wallHeight / 2
	elseif Grid.isWall(kind) then
		if slot.side == "X" then
			x -= HALF
			turn = 90
		else
			z -= HALF
		end
		y += Config.wallHeight / 2
	elseif kind == "Floor" then
		y -= Config.floorThickness / 2
	elseif kind == "Roof" then
		if slot.turn == 4 then
			y += Config.wallHeight + Config.floorThickness / 2
			turn = 0
		else
			y += Config.wallHeight + Config.roofRise / 2
		end
	elseif Grid.isLadder(slot) then
		local alongX, alongZ = Grid.direction(slot.turn or 0)
		x += alongX * (HALF + LADDER_OFFSET)
		z += alongZ * (HALF + LADDER_OFFSET)
	elseif kind == "Stairs" then
		y += STOREY / 2
	else
		y += 1.5
	end
	if slot.storey == 0 then
		y = -Config.floorThickness
	end

	local worldX, worldZ = Grid.pointToWorld(house, x, z)
	return { x = worldX, y = house.y + y, z = worldZ, turn = house.turn + turn }
end

-- The slot of this kind that a point in the world is closest to. It may be taken or have no support.
function Grid.nearest(
	house: HousePlace,
	kind: Kind,
	x: number,
	y: number,
	z: number,
	turn: number
): Slot
	local localX, localZ = Grid.pointToHouse(house, x, z)
	local height = y - house.y
	local rule = RULES[kind]
	-- Aiming at the top of a floor means the storey that stands on it.
	local storey = math.floor((height + 0.5) / STOREY) + 1
	if kind == "Floor" then
		storey = math.round(height / STOREY) + 1
	elseif kind == "Roof" then
		storey = math.floor((height - 1.5) / STOREY) + 1
	end
	storey = math.clamp(storey, rule.lowest, rule.highest)

	local squareX, squareZ = squareOf(localX), squareOf(localZ)
	if kind == "Post" then
		return {
			kind = kind,
			x = squareOf(localX + HALF),
			z = squareOf(localZ + HALF),
			storey = storey,
		}
	elseif rule.hasSide then
		local fromX, fromZ = localX - squareX * SQUARE, localZ - squareZ * SQUARE
		if math.abs(fromX) > math.abs(fromZ) then
			if fromX > 0 then
				squareX += 1
			end
			return { kind = kind, x = squareX, z = squareZ, storey = storey, side = "X" }
		end
		if fromZ > 0 then
			squareZ += 1
		end
		return { kind = kind, x = squareX, z = squareZ, storey = storey, side = "Z" }
	elseif kind == "Stairs" and storey == 0 then
		return Grid.nearestLadder(localX, localZ)
	end
	local slot: Slot = { kind = kind, x = squareX, z = squareZ, storey = storey }
	if rule.turns then
		slot.turn = turn
	end
	return slot
end

-- A ladder hangs outside its square, so the closest one may belong to the square next to the point's.
function Grid.nearestLadder(localX: number, localZ: number): Slot
	local middleX, middleZ = squareOf(localX), squareOf(localZ)
	local bestX, bestZ, bestTurn = middleX, middleZ, 0
	local bestDistance = math.huge
	for squareX = middleX - 1, middleX + 1 do
		for squareZ = middleZ - 1, middleZ + 1 do
			for turn = 0, 3 do
				local alongX, alongZ = Grid.direction(turn)
				local fromX = squareX * SQUARE + alongX * (HALF + LADDER_OFFSET) - localX
				local fromZ = squareZ * SQUARE + alongZ * (HALF + LADDER_OFFSET) - localZ
				local distance = fromX * fromX + fromZ * fromZ
				if distance < bestDistance then
					bestDistance = distance
					bestX, bestZ, bestTurn = squareX, squareZ, turn
				end
			end
		end
	end
	return { kind = "Stairs", x = bestX, z = bestZ, storey = 0, turn = bestTurn }
end

return Grid
