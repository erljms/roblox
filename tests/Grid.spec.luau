-- Tests for src/shared/Building/Grid.luau.

local Grid = require("../src/shared/Building/Grid")

local HOUSE = { x = 100, y = 7, z = -40, turn = 0 }
local TURNED = { x = 100, y = 7, z = -40, turn = 45 }

-- One of everything, away from the middle.
local ONE_OF_EACH: { Grid.Slot } = {
	{ kind = "Post", x = 2, z = -3, storey = 0 },
	{ kind = "Post", x = 2, z = -3, storey = 2 },
	{ kind = "Floor", x = 2, z = -3, storey = 1 },
	{ kind = "Floor", x = 2, z = -3, storey = 3 },
	{ kind = "Wall", x = 2, z = -3, storey = 1, side = "X" },
	{ kind = "Window", x = 2, z = -3, storey = 2, side = "Z" },
	{ kind = "Door", x = -2, z = 3, storey = 3, side = "X" },
	{ kind = "Stairs", x = 2, z = -3, storey = 1, turn = 3 },
	{ kind = "Stairs", x = 2, z = -3, storey = 0, turn = 0 },
	{ kind = "Stairs", x = 2, z = -3, storey = 0, turn = 1 },
	{ kind = "Stairs", x = 2, z = -3, storey = 0, turn = 2 },
	{ kind = "Stairs", x = 2, z = -3, storey = 0, turn = 3 },
	{ kind = "Roof", x = 2, z = -3, storey = 1, turn = 2 },
	{ kind = "Roof", x = 2, z = -3, storey = 3, turn = 4 },
	{ kind = "Baul", x = 2, z = -3, storey = 2, turn = 1 },
}

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 0.001
end

return {
	["a wall, window and door on the same edge share a key"] = function()
		local wall = Grid.key({ kind = "Wall", x = 1, z = 2, storey = 1, side = "X" })
		assert(wall == Grid.key({ kind = "Window", x = 1, z = 2, storey = 1, side = "X" }))
		assert(wall == Grid.key({ kind = "Door", x = 1, z = 2, storey = 1, side = "X" }))
		assert(wall ~= Grid.key({ kind = "Wall", x = 1, z = 2, storey = 1, side = "Z" }))
		assert(wall ~= Grid.key({ kind = "Wall", x = 1, z = 2, storey = 2, side = "X" }))
	end,

	["every slot has its own key"] = function()
		local seen: { [string]: boolean } = {}
		for _, slot in ONE_OF_EACH do
			local key = Grid.key(slot)
			assert(not seen[key], `{key} is used twice`)
			seen[key] = true
		end
	end,

	["a roof and the floor above it can't both exist"] = function()
		local roof = Grid.key({ kind = "Roof", x = 0, z = 0, storey = 1, turn = 0 })
		assert(roof == Grid.key({ kind = "Floor", x = 0, z = 0, storey = 2 }))
	end,

	["the east edge of square 0 is the west edge of square 1"] = function()
		local slot = Grid.nearest(HOUSE, "Wall", HOUSE.x + 3.5, HOUSE.y + 4, HOUSE.z, 0)
		assert(slot.x == 1 and slot.z == 0 and slot.side == "X", Grid.key(slot))
		slot = Grid.nearest(HOUSE, "Wall", HOUSE.x + 4.5, HOUSE.y + 4, HOUSE.z, 0)
		assert(slot.x == 1 and slot.z == 0 and slot.side == "X", Grid.key(slot))
	end,

	["the nearest slot to a piece is its own slot"] = function()
		for _, house in { HOUSE, TURNED } do
			for _, slot in ONE_OF_EACH do
				local at = Grid.toWorld(house, slot)
				local found = Grid.nearest(house, slot.kind, at.x, at.y, at.z, slot.turn or 0)
				assert(
					Grid.key(found) == Grid.key(slot) and found.turn == slot.turn,
					`{Grid.key(slot)} came back as {Grid.key(found)}`
				)
			end
		end
	end,

	["both halves of the first square are the same square"] = function()
		for _, kind in
			{ "Post", "Floor", "Wall", "Window", "Door", "Stairs", "Roof", "Baul" } :: { Grid.Kind }
		do
			for _, height in { -1, 5 } do
				-- A post stands on the corner of its square.
				local middle = if kind == "Post" then -4 else 0
				for _, offset in { { -3, -1 }, { -1, -3 }, { -1, 1 }, { 1, -1 } } do
					local x, z = HOUSE.x + middle + offset[1], HOUSE.z + middle + offset[2]
					local slot = Grid.nearest(HOUSE, kind, x, HOUSE.y + height, z, 0)
					for _, claim in Grid.claims(slot) do
						assert(not string.find(claim, "-0", 1, true), `{kind} gives {claim}`)
					end
				end
			end
		end
		local x, z = Grid.cellAt(HOUSE, HOUSE.x - 1, HOUSE.y + 3, HOUSE.z - 1)
		assert(Grid.floorKey(x, z, 1) == "F:0:0:1", Grid.floorKey(x, z, 1))
	end,

	["a client can't send minus zero to build in a taken place"] = function()
		local floor = Grid.fromClient({ kind = "Floor", x = -0, z = -0, storey = 1 })
		assert(floor and Grid.key(floor) == "F:0:0:1", "a second first floor")
		local ladder = Grid.fromClient({ kind = "Stairs", x = 0, z = 0, storey = -0, turn = -0 })
		assert(ladder and Grid.key(ladder) == "L:0:0:0", "a second ladder")
		local post = Grid.fromClient({ kind = "Post", x = 0, z = 0, storey = -0 })
		assert(post and Grid.key(post) == "P:0:0:0", "a second post")
	end,

	["a turned house turns its pieces around its middle"] = function()
		local slot: Grid.Slot = { kind = "Floor", x = 1, z = 0, storey = 1 }
		local at = Grid.toWorld({ x = 0, y = 0, z = 0, turn = 90 }, slot)
		-- The same way CFrame.Angles turns: 90 degrees takes +X to -Z.
		assert(near(at.x, 0) and near(at.z, -8) and at.turn == 90, `{at.x}, {at.z}`)
	end,

	["aiming at the top of a floor picks the storey that stands on it"] = function()
		local slot = Grid.nearest(HOUSE, "Wall", HOUSE.x + 3, HOUSE.y - 0.01, HOUSE.z, 0)
		assert(slot.storey == 1, `storey {slot.storey}`)
		slot = Grid.nearest(HOUSE, "Baul", HOUSE.x, HOUSE.y + 9.99, HOUSE.z, 0)
		assert(slot.storey == 2, `storey {slot.storey}`)
	end,

	["valid slots are accepted, also from a client"] = function()
		for _, slot in ONE_OF_EACH do
			assert(Grid.isValid(slot), Grid.key(slot))
			local copy = Grid.fromClient(slot)
			assert(copy and copy ~= slot and Grid.key(copy) == Grid.key(slot), Grid.key(slot))
		end
	end,

	["slots that make no sense are refused"] = function()
		local bad: { any } = {
			nil,
			5,
			"Floor",
			{},
			{ kind = "Castle", x = 0, z = 0, storey = 1 },
			{ kind = "Floor", x = 0 / 0, z = 0, storey = 1 },
			{ kind = "Floor", x = math.huge, z = 0, storey = 1 },
			{ kind = "Floor", x = 0.5, z = 0, storey = 1 },
			{ kind = "Floor", x = "1", z = 0, storey = 1 },
			{ kind = "Floor", x = 1000, z = 0, storey = 1 },
			{ kind = "Floor", x = 0, z = 0, storey = 4 },
			{ kind = "Floor", x = 0, z = 0, storey = 0 },
			{ kind = "Floor", x = 0, z = 0 },
			{ kind = "Wall", x = 0, z = 0, storey = 0, side = "X" },
			{ kind = "Wall", x = 0, z = 0, storey = 1 },
			{ kind = "Wall", x = 0, z = 0, storey = 1, side = "Y" },
			{ kind = "Stairs", x = 0, z = 0, storey = 3, turn = 0 },
			{ kind = "Stairs", x = 0, z = 0, storey = 1, turn = 4 },
			{ kind = "Stairs", x = 0, z = 0, storey = 1 },
			{ kind = "Roof", x = 0, z = 0, storey = 1, turn = 5 },
			{ kind = "Roof", x = 0, z = 0, storey = 1, turn = 0 / 0 },
		}
		for index = 1, 21 do
			assert(Grid.fromClient(bad[index]) == nil, `bad slot {index} was accepted`)
		end
	end,

	["a slot from a client keeps only what it needs"] = function()
		local slot: any = Grid.fromClient({
			kind = "Floor",
			x = 0,
			z = 0,
			storey = 1,
			side = "X",
			turn = 2,
			material = "Bato",
		})
		assert(slot.side == nil and slot.turn == nil and slot.material == nil)
	end,

	["stairs block the floor right above them"] = function()
		local stairs: Grid.Slot = { kind = "Stairs", x = 0, z = 0, storey = 1, turn = 0 }
		local above = Grid.key({ kind = "Floor", x = 0, z = 0, storey = 2 })
		assert(table.find(Grid.claims(stairs), above), "the floor above is free")
		assert(table.find(Grid.claims(stairs), Grid.key(stairs)), "its own key is free")
	end,

	["a ladder keeps the square it hangs over free of floor"] = function()
		local ladder: Grid.Slot = { kind = "Stairs", x = 0, z = 0, storey = 0, turn = 0 }
		local at = Grid.toWorld({ x = 0, y = 0, z = 0, turn = 0 }, ladder)
		local outside = Grid.nearest({ x = 0, y = 0, z = 0, turn = 0 }, "Floor", at.x, 0, at.z, 0)
		assert(outside.x ~= 0 or outside.z ~= 0, "the ladder is inside its own square")
		assert(table.find(Grid.claims(ladder), Grid.key(outside)), "a floor could cover it")
	end,
}
