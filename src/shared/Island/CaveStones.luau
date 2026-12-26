--!strict
-- The stones that glow a little in the iron cave: what they look like, and where they stand.

local Config = require("../Config/Island")
local Cave = require("./Cave")
local PlantShapes = require("./PlantShapes")
local Shape = require("./Shape")

export type Place = { x: number, y: number, z: number, turn: number }

local CaveStones = {}

-- Darker than white, so a stone looks like it has light in it and not like a lamp.
CaveStones.glow = { 126, 198, 176 }

local ROCK = { 62, 62, 70 }
local TOP = { 82, 82, 92 }
-- How far a stone's middle is from the wall behind it.
local FROM_WALL = 1.4
-- Iron doesn't grow this close to a stone.
local CLEAR = 5

local function stone(): PlantShapes.Model
	local model: PlantShapes.Model = {}
	PlantShapes.lump(model, 3.4, 0.8, ROCK, 0.7, 0, 0)
	PlantShapes.lump(model, 2.6, 0.8, TOP, 1.5, 0.3, 200)
	PlantShapes.lump(model, 1.8, 0.8, ROCK, 0.4, 1.8, 70)
	-- { size, out, yaw, height of the top }. Blunt pieces that stick out of the rock.
	for _, vein in
		{
			{ 0.7, 0.5, 20, 2.9 },
			{ 0.5, 1, 130, 2.3 },
			{ 0.55, 1.3, 260, 2.1 },
			{ 0.4, 1.9, 60, 1.4 },
		}
	do
		local size, top = vein[1], vein[4]
		local piece = PlantShapes.piece(
			"Block",
			{ size, top, size },
			CaveStones.glow,
			top / 2,
			vein[2],
			vein[3],
			-12,
			8
		)
		piece.material = "Neon"
		table.insert(model, piece)
	end
	return model
end

CaveStones.models = { GlowStone = stone() } :: { [string]: PlantShapes.Model }

-- Follows the floor from each place to the wall.
local function findPlaces(): { Place }
	local places: { Place } = {}
	for index, from in Config.cave.glowStones do
		local towardX, towardZ = math.cos(math.rad(from.angle)), math.sin(math.rad(from.angle))
		local floor =
			assert(Cave.floorAt(from.x, from.z, 100), "a glowing stone starts outside the cave")
		local out = 0
		-- As long as the floor goes on, plus the space for the stone itself.
		while true do
			local ahead = out + 0.25 + FROM_WALL
			local next = Cave.floorAt(from.x + towardX * ahead, from.z + towardZ * ahead, floor)
			if
				next == nil
				-- Beside the floor the wall leans out, so the lowest open place is higher there.
				or math.abs(next - floor) > 0.5
				or Cave.distanceTo(from.x + towardX * ahead, next + 1, from.z + towardZ * ahead)
					> 0
			then
				break
			end
			out += 0.25
		end
		table.insert(places, {
			x = from.x + towardX * out,
			y = Cave.floorAt(from.x + towardX * out, from.z + towardZ * out, floor) or floor,
			z = from.z + towardZ * out,
			turn = index * 2.1,
		})
	end
	return places
end

local places: { Place }? = nil

function CaveStones.places(): { Place }
	local found = places or findPlaces()
	places = found
	return found
end

function CaveStones.isNear(x: number, z: number): boolean
	for _, place in CaveStones.places() do
		if Shape.distance(x, z, place.x, place.z) < CLEAR then
			return true
		end
	end
	return false
end

return CaveStones
