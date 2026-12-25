-- Tests for src/shared/Building/Support.luau.

local Grid = require("../src/shared/Building/Grid")
local Support = require("../src/shared/Building/Support")

local function house(slots: { Grid.Slot }): { [string]: Grid.Slot }
	local pieces: { [string]: Grid.Slot } = {}
	for _, slot in slots do
		pieces[Grid.key(slot)] = slot
	end
	return pieces
end

local function post(x: number, z: number, storey: number): Grid.Slot
	return { kind = "Post", x = x, z = z, storey = storey }
end

local function floor(x: number, z: number, storey: number): Grid.Slot
	return { kind = "Floor", x = x, z = z, storey = storey }
end

local function wall(x: number, z: number, storey: number, side: Grid.Side): Grid.Slot
	return { kind = "Wall", x = x, z = z, storey = storey, side = side }
end

local function roof(x: number, z: number, storey: number): Grid.Slot
	return { kind = "Roof", x = x, z = z, storey = storey, turn = 0 }
end

-- Marks every post under the house as standing on the ground.
local function ground(pieces: { [string]: Grid.Slot }): { [string]: boolean }
	local onGround: { [string]: boolean } = {}
	for key, slot in pieces do
		if slot.storey == 0 and slot.kind == "Post" then
			onGround[key] = true
		end
	end
	return onGround
end

-- One square on four posts, with walls, a roof, stairs up and a baul.
local function small(): { [string]: Grid.Slot }
	return house({
		post(0, 0, 0),
		post(1, 0, 0),
		post(0, 1, 0),
		post(1, 1, 0),
		floor(0, 0, 1),
		wall(0, 0, 1, "X"),
		wall(1, 0, 1, "X"),
		wall(0, 0, 1, "Z"),
		roof(0, 0, 1),
		{ kind = "Baul", x = 0, z = 0, storey = 1, turn = 0 },
		{ kind = "Stairs", x = 0, z = 0, storey = 0, turn = 0 },
	})
end

local function count(found: { [string]: boolean }): number
	local total = 0
	for _, isStanding in found do
		if isStanding then
			total += 1
		end
	end
	return total
end

return {
	["a finished house stands"] = function()
		local pieces = small()
		assert(count(Support.standing(pieces, ground(pieces))) == 11)
	end,

	["losing 1 or 2 of 4 posts keeps the floor"] = function()
		local pieces = small()
		pieces[Grid.key(post(0, 0, 0))] = nil
		assert(count(Support.standing(pieces, ground(pieces))) == 10, "3 posts")
		pieces[Grid.key(post(1, 0, 0))] = nil
		assert(count(Support.standing(pieces, ground(pieces))) == 9, "2 posts")
	end,

	["with 1 post left everything on it falls"] = function()
		local pieces = small()
		pieces[Grid.key(post(0, 0, 0))] = nil
		pieces[Grid.key(post(1, 0, 0))] = nil
		pieces[Grid.key(post(0, 1, 0))] = nil
		local standing = Support.standing(pieces, ground(pieces))
		assert(count(standing) == 1 and standing[Grid.key(post(1, 1, 0))])
	end,

	["a floor reaches 1 square past its support, not 2"] = function()
		local pieces = small()
		-- The 2 posts on the edge hold this one up too.
		pieces[Grid.key(floor(1, 0, 1))] = floor(1, 0, 1)
		pieces[Grid.key(floor(2, 0, 1))] = floor(2, 0, 1)
		pieces[Grid.key(floor(3, 0, 1))] = floor(3, 0, 1)
		local standing = Support.standing(pieces, ground(pieces))
		assert(standing[Grid.key(floor(1, 0, 1))], "the one on 2 posts fell")
		assert(standing[Grid.key(floor(2, 0, 1))], "1 past fell")
		assert(not standing[Grid.key(floor(3, 0, 1))], "2 past stands")
	end,

	["a roof reaches 1 square past its support, not 2"] = function()
		local pieces = small()
		pieces[Grid.key(roof(1, 0, 1))] = roof(1, 0, 1)
		pieces[Grid.key(roof(2, 0, 1))] = roof(2, 0, 1)
		local standing = Support.standing(pieces, ground(pieces))
		assert(standing[Grid.key(roof(1, 0, 1))], "1 past fell")
		assert(not standing[Grid.key(roof(2, 0, 1))], "2 past stands")
	end,

	["a floor on the ground needs no posts"] = function()
		local pieces = house({ floor(0, 0, 1), wall(0, 0, 1, "X") })
		assert(count(Support.standing(pieces, { [Grid.key(floor(0, 0, 1))] = true })) == 2)
		assert(count(Support.standing(pieces, {})) == 0)
	end,

	["floors that only hold up each other fall"] = function()
		local pieces = house({ floor(0, 0, 1), floor(1, 0, 1) })
		assert(count(Support.standing(pieces, {})) == 0)
	end,

	["a second storey needs 2 walls or posts under it"] = function()
		local pieces = house({
			floor(0, 0, 1),
			wall(0, 0, 1, "X"),
			wall(1, 0, 1, "X"),
			post(0, 1, 1),
			floor(0, 0, 2),
			wall(0, 0, 2, "X"),
		})
		local onGround = { [Grid.key(floor(0, 0, 1))] = true }
		local upstairs = Grid.key(floor(0, 0, 2))
		assert(Support.standing(pieces, onGround)[upstairs], "3 supports")
		pieces[Grid.key(wall(0, 0, 1, "X"))] = nil
		assert(Support.standing(pieces, onGround)[upstairs], "2 supports")
		pieces[Grid.key(wall(1, 0, 1, "X"))] = nil
		local standing = Support.standing(pieces, onGround)
		assert(not standing[upstairs], "1 support")
		assert(not standing[Grid.key(wall(0, 0, 2, "X"))], "its wall")
		assert(standing[Grid.key(floor(0, 0, 1))], "the ground floor")
	end,

	["a wall stands on a floor on either side"] = function()
		local pieces = house({ floor(0, 0, 1), wall(1, 0, 1, "X"), wall(2, 0, 1, "X") })
		local standing = Support.standing(pieces, { [Grid.key(floor(0, 0, 1))] = true })
		assert(standing[Grid.key(wall(1, 0, 1, "X"))], "the edge of the floor")
		assert(not standing[Grid.key(wall(2, 0, 1, "X"))], "no floor beside it")
	end,
}
