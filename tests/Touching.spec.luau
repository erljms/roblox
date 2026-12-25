-- Tests for src/shared/Building/Touching.luau.

local Grid = require("../src/shared/Building/Grid")
local Touching = require("../src/shared/Building/Touching")

return {
	["pieces touch when they share an edge"] = function()
		local floor: Grid.Slot = { kind = "Floor", x = 0, z = 0, storey = 1 }
		local touching: { Grid.Slot } = {
			{ kind = "Floor", x = 1, z = 0, storey = 1 },
			{ kind = "Wall", x = 0, z = 0, storey = 1, side = "X" },
			{ kind = "Wall", x = 1, z = 0, storey = 1, side = "X" },
			{ kind = "Post", x = 1, z = 1, storey = 0 },
			{ kind = "Baul", x = 0, z = 0, storey = 1, turn = 0 },
			{ kind = "Stairs", x = 0, z = 0, storey = 1, turn = 0 },
			{ kind = "Stairs", x = 0, z = 0, storey = 0, turn = 0 },
		}
		for _, other in touching do
			assert(Touching.touches(floor, other), Grid.key(other))
			assert(Touching.touches(other, floor), `{Grid.key(other)} the other way`)
		end
		local apart: { Grid.Slot } = {
			{ kind = "Floor", x = 1, z = 1, storey = 1 },
			{ kind = "Floor", x = 2, z = 0, storey = 1 },
			{ kind = "Floor", x = 0, z = 0, storey = 2 },
			{ kind = "Wall", x = 0, z = 0, storey = 2, side = "X" },
			{ kind = "Baul", x = 1, z = 0, storey = 1, turn = 0 },
			{ kind = "Roof", x = 0, z = 0, storey = 1, turn = 0 },
		}
		for _, other in apart do
			assert(not Touching.touches(floor, other), Grid.key(other))
			assert(not Touching.touches(other, floor), `{Grid.key(other)} the other way`)
		end
		local wall: Grid.Slot = { kind = "Wall", x = 0, z = 0, storey = 1, side = "X" }
		assert(Touching.touches(wall, { kind = "Roof", x = 0, z = 0, storey = 1, turn = 0 }))
		assert(Touching.touches(wall, { kind = "Wall", x = 0, z = 0, storey = 1, side = "Z" }))
	end,
}
