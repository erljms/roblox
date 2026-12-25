-- Tests for src/shared/Building/Rooms.luau.

local Grid = require("../src/shared/Building/Grid")
local Rooms = require("../src/shared/Building/Rooms")

type Pieces = { [string]: Grid.Slot }

local function add(pieces: Pieces, slot: Grid.Slot)
	pieces[Grid.key(slot)] = slot
end

local function remove(pieces: Pieces, slot: Grid.Slot)
	local key = Grid.key(slot)
	assert(pieces[key], `{key} isn't there`)
	pieces[key] = nil
end

local function edge(
	kind: Grid.Kind,
	x: number,
	z: number,
	storey: number,
	side: Grid.Side
): Grid.Slot
	return { kind = kind, x = x, z = z, storey = storey, side = side }
end

local function roof(x: number, storey: number): Grid.Slot
	return { kind = "Roof", x = x, z = 0, storey = storey, turn = 0 }
end

-- A row of joined squares along x with walls around it, a door in the first one, and roofs.
local function room(squares: number, storey: number, pieces: Pieces): Pieces
	for x = 0, squares - 1 do
		add(pieces, { kind = "Floor", x = x, z = 0, storey = storey })
		add(pieces, roof(x, storey))
		add(pieces, edge(if x == 0 then "Door" else "Wall", x, 0, storey, "Z"))
		add(pieces, edge("Window", x, 1, storey, "Z"))
	end
	add(pieces, edge("Wall", 0, 0, storey, "X"))
	add(pieces, edge("Wall", squares, 0, storey, "X"))
	return pieces
end

return {
	["a closed room is indoors, and only that"] = function()
		local indoors = Rooms.indoors(room(1, 1, {}))
		assert(indoors["0:0:1"], "the room is outdoors")
		assert(not indoors["1:0:1"] and not indoors["0:0:2"], "outside is indoors")
	end,

	["a room without its roof, a wall or its floor is outdoors"] = function()
		local gaps: { Grid.Slot } =
			{ roof(0, 1), edge("Wall", 1, 0, 1, "X"), { kind = "Floor", x = 0, z = 0, storey = 1 } }
		for _, gap in gaps do
			local pieces = room(1, 1, {})
			remove(pieces, gap)
			assert(not Rooms.indoors(pieces)["0:0:1"], Grid.key(gap))
		end
	end,

	["joined squares are indoors together or not at all"] = function()
		local pieces = room(2, 1, {})
		local indoors = Rooms.indoors(pieces)
		assert(indoors["0:0:1"] and indoors["1:0:1"], "both should be indoors")
		remove(pieces, roof(1, 1))
		indoors = Rooms.indoors(pieces)
		assert(not indoors["0:0:1"] and not indoors["1:0:1"], "both should be outdoors")
		add(pieces, edge("Wall", 1, 0, 1, "X"))
		indoors = Rooms.indoors(pieces)
		assert(indoors["0:0:1"] and not indoors["1:0:1"], "a wall between them splits them")
	end,

	["upstairs can be indoors while downstairs is open"] = function()
		local pieces = room(1, 1, {})
		remove(pieces, roof(0, 1))
		room(1, 2, pieces)
		remove(pieces, edge("Wall", 0, 0, 1, "X"))
		local indoors = Rooms.indoors(pieces)
		assert(not indoors["0:0:1"] and indoors["0:0:2"])
	end,

	["stairs join two storeys"] = function()
		local pieces = room(2, 1, {})
		remove(pieces, roof(0, 1))
		remove(pieces, roof(1, 1))
		room(2, 2, pieces)
		remove(pieces, { kind = "Floor", x = 1, z = 0, storey = 2 })
		add(pieces, { kind = "Stairs", x = 1, z = 0, storey = 1, turn = 0 })
		local indoors = Rooms.indoors(pieces)
		assert(indoors["0:0:1"] and indoors["1:0:1"] and indoors["0:0:2"] and indoors["1:0:2"])
		remove(pieces, roof(0, 2))
		assert(next(Rooms.indoors(pieces)) == nil, "a gap upstairs opens downstairs too")
	end,

	["someone is trapped only when walls leave no door and no way out"] = function()
		local pieces = room(1, 1, {})
		assert(Rooms.enclosed(pieces, true)["0:0:1"] == nil, "the door is a way out")
		assert(Rooms.enclosed(pieces, false)["0:0:1"], "a locked door is not")
		add(pieces, edge("Wall", 0, 0, 1, "Z"))
		assert(Rooms.enclosed(pieces, true)["0:0:1"], "no door")
		remove(pieces, roof(0, 1))
		assert(Rooms.enclosed(pieces, true)["0:0:1"], "walls are too high to jump")
		remove(pieces, edge("Wall", 1, 0, 1, "X"))
		assert(next(Rooms.enclosed(pieces, true)) == nil, "a missing wall is a way out")
	end,

	["walls around bare ground trap people too"] = function()
		local pieces: Pieces = {}
		add(pieces, edge("Wall", 0, 0, 1, "X"))
		add(pieces, edge("Wall", 1, 0, 1, "X"))
		add(pieces, edge("Wall", 0, 0, 1, "Z"))
		add(pieces, edge("Wall", 0, 1, 1, "Z"))
		assert(Rooms.enclosed(pieces, true)["0:0:1"])
	end,

	["upstairs has a way out over an open edge or down the stairs"] = function()
		local pieces = room(1, 1, {})
		remove(pieces, roof(0, 1))
		add(pieces, { kind = "Floor", x = 0, z = 0, storey = 2 })
		assert(Rooms.enclosed(pieces, false)["0:0:2"] == nil, "jumping off the edge")
		room(2, 1, pieces)
		remove(pieces, roof(1, 1))
		room(2, 2, pieces)
		remove(pieces, { kind = "Floor", x = 1, z = 0, storey = 2 })
		add(pieces, edge("Wall", 0, 0, 2, "Z"))
		remove(pieces, edge("Wall", 1, 0, 1, "Z"))
		assert(Rooms.enclosed(pieces, false)["0:0:2"] == nil, "down through the hole")
	end,
}
