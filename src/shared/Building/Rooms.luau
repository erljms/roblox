--!strict
--!native
-- Which squares of a house are indoors, and which ones someone can't get out of. Squares are named
-- "x:z:storey".

local Config = require("../Config/Building")
local Grid = require("./Grid")

type Pieces = { [string]: Grid.Slot }
type Cell = { x: number, z: number, storey: number }

local Rooms = {}

function Rooms.cellKey(x: number, z: number, storey: number): string
	return `{x}:{z}:{storey}`
end

-- The key of the edge between a square and the one a quarter turn points at.
local function edgeToward(x: number, z: number, storey: number, turn: number): string
	local alongX, alongZ = Grid.direction(turn)
	if alongX ~= 0 then
		return Grid.edgeKey(math.max(x, x + alongX), z, storey, "X")
	end
	return Grid.edgeKey(x, math.max(z, z + alongZ), storey, "Z")
end

-- Every square that has a floor or something over it.
local function squaresOf(pieces: Pieces): { [string]: Cell }
	local cells: { [string]: Cell } = {}
	for _, slot in pieces do
		if slot.kind == "Floor" or slot.kind == "Roof" then
			cells[Rooms.cellKey(slot.x, slot.z, slot.storey)] =
				{ x = slot.x, z = slot.z, storey = slot.storey }
		end
	end
	return cells
end

-- A square is indoors when it has a floor and a cover, and walls, windows or doors close off every way to a
-- square that hasn't. Open doors count as closed, so using one doesn't let the cold in. Stairs join their
-- square to the one above.
function Rooms.indoors(pieces: Pieces): { [string]: boolean }
	local closed: { [string]: Cell } = {}
	for key, cell in squaresOf(pieces) do
		local x, z, storey = cell.x, cell.z, cell.storey
		local hasFloor = pieces[Grid.floorKey(x, z, storey)] ~= nil
			or (storey > 1 and pieces[Grid.stairsKey(x, z, storey - 1)] ~= nil)
		local hasCover = pieces[Grid.floorKey(x, z, storey + 1)] ~= nil
			or pieces[Grid.stairsKey(x, z, storey)] ~= nil
		if hasFloor and hasCover then
			closed[key] = cell
		end
	end

	-- The squares that air can reach this one from.
	local function openTo(cell: Cell): { string }
		local keys: { string } = {}
		for turn = 0, 3 do
			if pieces[edgeToward(cell.x, cell.z, cell.storey, turn)] == nil then
				local alongX, alongZ = Grid.direction(turn)
				table.insert(keys, Rooms.cellKey(cell.x + alongX, cell.z + alongZ, cell.storey))
			end
		end
		if pieces[Grid.stairsKey(cell.x, cell.z, cell.storey)] then
			table.insert(keys, Rooms.cellKey(cell.x, cell.z, cell.storey + 1))
		end
		if pieces[Grid.stairsKey(cell.x, cell.z, cell.storey - 1)] then
			table.insert(keys, Rooms.cellKey(cell.x, cell.z, cell.storey - 1))
		end
		return keys
	end

	-- Start with everything closed, and spread the outdoors in from each gap.
	local outdoors: { string } = {}
	for key, cell in closed do
		for _, neighbor in openTo(cell) do
			if closed[neighbor] == nil then
				table.insert(outdoors, key)
				break
			end
		end
	end
	while #outdoors > 0 do
		local key = table.remove(outdoors) :: string
		local cell = closed[key]
		if cell then
			closed[key] = nil
			for _, neighbor in openTo(cell) do
				if closed[neighbor] then
					table.insert(outdoors, neighbor)
				end
			end
		end
	end

	local indoors: { [string]: boolean } = {}
	for key in closed do
		indoors[key] = true
	end
	return indoors
end

-- Squares that someone standing there can't leave. They can walk where there is no wall, drop through a
-- missing floor and climb stairs. They can't jump over a wall, so a roof makes no difference.
function Rooms.enclosed(pieces: Pieces, canUseDoors: boolean): { [string]: boolean }
	-- One square of margin on each side is outside for sure.
	local low = { x = math.huge, z = math.huge }
	local high = { x = -math.huge, z = -math.huge }
	for _, slot in pieces do
		low.x, high.x = math.min(low.x, slot.x - 1), math.max(high.x, slot.x + 1)
		low.z, high.z = math.min(low.z, slot.z - 1), math.max(high.z, slot.z + 1)
	end

	local free: { [string]: boolean } = {}
	local toVisit: { Cell } = {}
	local function reach(x: number, z: number, storey: number)
		if x < low.x or x > high.x or z < low.z or z > high.z then
			return
		end
		if storey < 1 or storey > Config.maxStoreys then
			return
		end
		local key = Rooms.cellKey(x, z, storey)
		if not free[key] then
			free[key] = true
			table.insert(toVisit, { x = x, z = z, storey = storey })
		end
	end
	for storey = 1, Config.maxStoreys do
		reach(low.x, low.z, storey)
	end

	-- Walk backward from outside to every square that leads there.
	while #toVisit > 0 do
		local cell = table.remove(toVisit) :: Cell
		local x, z, storey = cell.x, cell.z, cell.storey
		for turn = 0, 3 do
			local edge = pieces[edgeToward(x, z, storey, turn)]
			if edge == nil or (canUseDoors and edge.kind == "Door") then
				local alongX, alongZ = Grid.direction(turn)
				reach(x + alongX, z + alongZ, storey)
			end
		end
		if pieces[Grid.floorKey(x, z, storey + 1)] == nil then
			reach(x, z, storey + 1)
		end
		if pieces[Grid.stairsKey(x, z, storey - 1)] then
			reach(x, z, storey - 1)
		end
	end

	local enclosed: { [string]: boolean } = {}
	for x = low.x + 1, high.x - 1 do
		for z = low.z + 1, high.z - 1 do
			for storey = 1, Config.maxStoreys do
				local key = Rooms.cellKey(x, z, storey)
				if not free[key] then
					enclosed[key] = true
				end
			end
		end
	end
	return enclosed
end

return Rooms
