--!strict
-- Which pieces of a house touch each other. Fire spreads along this.

local Grid = require("./Grid")

type Slot = Grid.Slot

local Touching = {}

-- The grid corners a piece reaches, as { x, z, level }. Level 1 is the first floor.
local function corners(slot: Slot): { { number } }
	local x, z, storey = slot.x, slot.z, slot.storey
	if slot.kind == "Post" then
		return { { x, z, storey }, { x, z, storey + 1 } }
	elseif Grid.isWall(slot.kind) then
		local endX, endZ =
			if slot.side == "X" then x else x + 1, if slot.side == "X" then z + 1 else z
		return {
			{ x, z, storey },
			{ endX, endZ, storey },
			{ x, z, storey + 1 },
			{ endX, endZ, storey + 1 },
		}
	elseif Grid.isLadder(slot) then
		local alongX, alongZ = Grid.direction(slot.turn or 0)
		local edgeX, edgeZ = if alongX > 0 then x + 1 else x, if alongZ > 0 then z + 1 else z
		local endX, endZ =
			if alongX ~= 0 then edgeX else x + 1, if alongX ~= 0 then z + 1 else edgeZ
		return { { edgeX, edgeZ, 1 }, { endX, endZ, 1 } }
	end

	local found: { { number } } = {}
	local levels = if slot.kind == "Roof"
		then { storey + 1 }
		elseif slot.kind == "Stairs" then { storey, storey + 1 }
		else { storey }
	for _, level in levels do
		for _, offset in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
			table.insert(found, { x + offset[1], z + offset[2], level })
		end
	end
	return found
end

-- True when two pieces of one house share an edge. A post is a line, so one corner is enough for it.
function Touching.touches(a: Slot, b: Slot): boolean
	if math.abs(a.x - b.x) > 1 or math.abs(a.z - b.z) > 1 or math.abs(a.storey - b.storey) > 1 then
		return false
	end
	if a.kind == "Baul" or b.kind == "Baul" then
		-- It stands in the middle of its square, away from the walls.
		local other = if a.kind == "Baul" then b else a
		return other.kind == "Floor" and a.x == b.x and a.z == b.z and a.storey == b.storey
	end
	local needed = if a.kind == "Post" or b.kind == "Post" then 1 else 2
	local shared = 0
	local ofB = corners(b)
	for _, corner in corners(a) do
		for _, other in ofB do
			if corner[1] == other[1] and corner[2] == other[2] and corner[3] == other[3] then
				shared += 1
			end
		end
	end
	return shared >= needed
end

return Touching
