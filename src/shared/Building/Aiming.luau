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
local function roomBehindWall(house: House, roof: Grid.Slot, x: number, z: number): Grid.Slot?
	if hasFloor(house, roof.x, roof.z, roof.storey) then
		return nil
	end
	local localX, localZ = Grid.pointToHouse(house.place, x, z)
	local fromX, fromZ = localX - roof.x * Config.square, localZ - roof.z * Config.square
	-- All four edges, because near the end of a wall another edge can be closer than the wall's own.
	for turn = 0, 3 do
		local alongX, alongZ = Grid.direction(turn)
		local toEdge = Config.square / 2 - (fromX * alongX + fromZ * alongZ)
		local wallKey = Grid.edgeKey(
			roof.x + math.max(alongX, 0),
			roof.z + math.max(alongZ, 0),
			roof.storey,
			if alongX ~= 0 then "X" else "Z"
		)
		if toEdge <= Config.wallThickness and house.slots[wallKey] then
			local behind = table.clone(roof)
			behind.x += alongX
			behind.z += alongZ
			if
				hasFloor(house, behind.x, behind.z, behind.storey)
				and not house.claimed[Grid.key(behind)]
			then
				return behind
			end
		end
	end
	return nil
end

local function pickRoof(house: House, slot: Grid.Slot, x: number, z: number): Grid.Slot
	local behind = roomBehindWall(house, slot, x, z)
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
		return pickRoof(house, slot, x, z)
	end
	return slot
end

return Aiming
