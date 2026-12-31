-- Tests for src/shared/Building/Aiming.luau.

local Aiming = require("../src/shared/Building/Aiming")
local Grid = require("../src/shared/Building/Grid")

local PLACE = { x = 100, y = 7, z = -40, turn = 0 }
local TURNED = { x = 100, y = 7, z = -40, turn = 45 }

local function houseOf(place: Grid.HousePlace, pieces: { Grid.Slot }): Aiming.House
	local house: Aiming.House = { place = place, slots = {}, claimed = {} }
	for _, slot in pieces do
		house.slots[Grid.key(slot)] = slot
		for _, claim in Grid.claims(slot) do
			house.claimed[claim] = true
		end
	end
	return house
end

-- One room: a floor with a wall on each side.
local function room(): { Grid.Slot }
	return {
		{ kind = "Floor", x = 0, z = 0, storey = 1 },
		{ kind = "Wall", x = 0, z = 0, storey = 1, side = "X" },
		{ kind = "Wall", x = 1, z = 0, storey = 1, side = "X" },
		{ kind = "Wall", x = 0, z = 0, storey = 1, side = "Z" },
		{ kind = "Door", x = 0, z = 1, storey = 1, side = "Z" },
	}
end

-- Aims at a point of the house's own grid.
local function pick(house: Aiming.House, kind: Grid.Kind, x: number, up: number, z: number): string
	local worldX, worldZ = Grid.pointToWorld(house.place, x, z)
	return Grid.key(Aiming.pick(house, kind, worldX, house.place.y + up, worldZ, 0))
end

return {
	["a roof goes over the room when aiming at a wall, from inside and outside"] = function()
		for _, place in { PLACE, TURNED } do
			local house = houseOf(place, room())
			for _, distance in { 3.6, 4.4 } do
				for _, at in
					{ { distance, 1 }, { -distance, 1 }, { 1, distance }, { 1, -distance } }
				do
					local key = pick(house, "Roof", at[1], 6, at[2])
					assert(key == "F:0:0:2", `aiming at {at[1]}, {at[2]} gives {key}`)
				end
			end
		end
	end,

	["a roof goes over the room when aiming near the end of a wall from outside"] = function()
		for _, place in { PLACE, TURNED } do
			local house = houseOf(place, room())
			for _, along in { 3.7, 3.95, -3.7, -3.95 } do
				for _, at in { { 4.4, along }, { -4.4, along }, { along, 4.4 }, { along, -4.4 } } do
					local key = pick(house, "Roof", at[1], 6, at[2])
					assert(key == "F:0:0:2", `aiming at {at[1]}, {at[2]} gives {key}`)
				end
			end
		end
	end,

	["a roof goes over the upper room from the bottom to the top of its wall"] = function()
		local pieces = room()
		table.insert(pieces, { kind = "Floor", x = 0, z = 0, storey = 2 })
		table.insert(pieces, { kind = "Wall", x = 1, z = 0, storey = 2, side = "X" })
		local house = houseOf(PLACE, pieces)
		for _, height in { 10.1, 11, 12, 18 } do
			for _, along in { 0, 3.9, -3.9 } do
				local key = pick(house, "Roof", 4.4, height, along)
				assert(key == "F:0:0:3", `aiming at height {height} gives {key}`)
			end
		end
		-- The wall below it is where a roof over a porch goes.
		assert(pick(house, "Roof", 4.4, 6, 0) == "F:1:0:2")
	end,

	["an upper floor goes over the room when aiming at a wall from outside"] = function()
		local house = houseOf(PLACE, room())
		for _, along in { 0, 3.9, -3.9 } do
			local key = pick(house, "Floor", 4.4, 8, along)
			assert(key == "F:0:0:2", `aiming at {along} gives {key}`)
		end
		-- Low on the wall still means the ground floor next to it.
		assert(pick(house, "Floor", 4.4, 1, 0) == "F:1:0:1")
		-- With a floor there already, it is a balcony.
		local pieces = room()
		table.insert(pieces, { kind = "Floor", x = 0, z = 0, storey = 2 })
		assert(pick(houseOf(PLACE, pieces), "Floor", 4.4, 8, 0) == "F:1:0:2")
	end,

	["a roof can still go beside the room"] = function()
		local house = houseOf(PLACE, room())
		-- Away from the wall.
		assert(pick(house, "Roof", 6, 6, 0) == "F:1:0:2")
		-- At the wall, when the room already has its roof.
		local pieces = room()
		table.insert(pieces, { kind = "Roof", x = 0, z = 0, storey = 1, turn = 0 })
		assert(pick(houseOf(PLACE, pieces), "Roof", 4.4, 6, 0) == "F:1:0:2")
	end,

	["without a wall, the edge of a floor doesn't pull the roof back"] = function()
		local house = houseOf(PLACE, { { kind = "Floor", x = 0, z = 0, storey = 1 } })
		assert(pick(house, "Roof", 4.4, 6, 0) == "F:1:0:2")
	end,

	["aiming low on a wall upstairs means the roof above it"] = function()
		local pieces = room()
		table.insert(pieces, { kind = "Floor", x = 0, z = 0, storey = 2 })
		assert(pick(houseOf(PLACE, pieces), "Roof", 0, 10.5, 0) == "F:0:0:3")
	end,

	["a post goes on top of a floor that has no room under it"] = function()
		local house = houseOf(PLACE, { { kind = "Floor", x = 0, z = 0, storey = 1 } })
		local function post(x: number, z: number, up: number, room: number): string
			local worldX, worldZ = Grid.pointToWorld(PLACE, x, z)
			local slot = Aiming.pick(house, "Post", worldX, PLACE.y + up, worldZ, 0)
			return Grid.key(Aiming.postWithRoom(house, slot, room))
		end
		-- All four corners, aiming at the ground just outside.
		for _, corner in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
			local x, z = corner[1], corner[2]
			local key = post(x * 8 - 4, z * 8 - 4, -1, 0.2)
			assert(key == `P:{x}:{z}:1`, `corner {x}, {z} gives {key}`)
			-- A raised floor still gets its post under it.
			assert(post(x * 8 - 4, z * 8 - 4, -1, 0.5) == `P:{x}:{z}:0`)
		end
		-- Away from the floor there is nothing to stand on.
		assert(post(12, 4, -1, 0.2) == "P:2:1:0")
	end,

	["a ladder hangs on the side that has a floor"] = function()
		local house = houseOf(PLACE, { { kind = "Floor", x = 0, z = 0, storey = 1 } })
		for _, x in { 3.5, 4.5, 5 } do
			local key = pick(house, "Stairs", x, -2, 0)
			assert(key == "L:0:0:3", `{x} gives {key}`)
		end
	end,
}
