--!strict
-- Which slot the player means when they point at something. The closest slot isn't always the one, so this
-- picks between the likely ones. Plain math, so the tests can check it.

local Config = require("../Config/Building")
local Grid = require("./Grid")

-- What this needs to know of a house. Site.HouseState has it all.
export type House = {
	place: Grid.HousePlace,
	slots: { [string]: Grid.Slot },
	claimed: { [string]: boolean },
}

local Aiming = {}

local function hasFloor(house: House, x: number, z: number, storey: number): boolean
	local slot = house.slots[Grid.floorKey(x, z, storey)]
	return slot ~= nil and slot.kind == "Floor"
end

-- The same edge seen from the other side: uses the side that has a floor.
local function pickLadder(house: House, slot: Grid.Slot): Grid.Slot
	local turn = slot.turn or 0
	local alongX, alongZ = Grid.direction(turn)
	local other: Grid.Slot = {
		kind = "Stairs",
		x = slot.x + alongX,
		z = slot.z + alongZ,
		storey = 0,
		turn = (turn + 2) % 4,
	}
	local isOther = hasFloor(house, other.x, other.z, 1) and not hasFloor(house, slot.x, slot.z, 1)
	return if isOther then other else slot
end

-- From outside, the point on a wall belongs to the square next to the room. This gives the room behind the
-- wall, or nil when the player didn't point at a wall of a room without a roof.
local function roomBehindWall(
	house: House,
	roof: Grid.Slot,
	x: number,
	y: number,
	z: number
): Grid.Slot?
	if hasFloor(house, roof.x, roof.z, roof.storey) then
		return nil
	end
	local wall = Grid.nearest(house.place, "Wall", x, y, z, 0)
	wall.storey = roof.storey
	local isOnX = wall.side == "X"
	local localX, localZ = Grid.pointToHouse(house.place, x, z)
	local toEdge = if isOnX
		then localX - (wall.x - 0.5) * Config.square
		else localZ - (wall.z - 0.5) * Config.square
	if math.abs(toEdge) > Config.wallThickness or house.slots[Grid.key(wall)] == nil then
		return nil
	end

	local behind = table.clone(roof)
	if isOnX then
		behind.x = if roof.x == wall.x then wall.x - 1 else wall.x
	else
		behind.z = if roof.z == wall.z then wall.z - 1 else wall.z
	end
	local canCover = hasFloor(house, behind.x, behind.z, behind.storey)
		and not house.claimed[Grid.key(behind)]
	return if canCover then behind else nil
end

local function pickRoof(house: House, slot: Grid.Slot, x: number, y: number, z: number): Grid.Slot
	local behind = roomBehindWall(house, slot, x, y, z)
	if behind then
		return behind
	elseif house.claimed[Grid.key(slot)] then
		-- Upstairs, aiming low on a wall still means the roof above.
		local above = table.clone(slot)
		above.storey += 1
		return if Grid.isValid(above) then above else slot
	end
	return slot
end

-- `turn` is the way the player turned the piece.
function Aiming.pick(
	house: House,
	kind: Grid.Kind,
	x: number,
	y: number,
	z: number,
	turn: number
): Grid.Slot
	local slot = Grid.nearest(house.place, kind, x, y, z, turn)
	if Grid.isLadder(slot) then
		return pickLadder(house, slot)
	elseif kind == "Roof" then
		return pickRoof(house, slot, x, y, z)
	end
	return slot
end

return Aiming
