-- Tests for the siren tower on the peak: where it stands, how it keeps players out, and how it sounds.

local Carnation = require("../src/shared/Island/Carnation")
local Cave = require("../src/shared/Island/Cave")
local Config = require("../src/shared/Config/Island")
local Grid = require("../src/shared/Building/Grid")
local PieceTurns = require("../src/shared/Island/PieceTurns")
local PlantShapes = require("../src/shared/Island/PlantShapes")
local ResourceSpots = require("../src/shared/Island/ResourceSpots")
local Rooms = require("../src/shared/Building/Rooms")
local Scenery = require("../src/shared/Island/Scenery")
local Shape = require("../src/shared/Island/Shape")
local SirenFence = require("../src/shared/Island/SirenFence")
local SirenTower = require("../src/shared/Island/SirenTower")
local SirenTowerShape = require("../src/shared/Island/SirenTowerShape")
local Spawns = require("../src/shared/Island/Spawns")
local Zones = require("../src/shared/Island/Zones")

local rule = Config.sirenTower
-- How high a player jumps, with room to spare.
local JUMP = 8
-- A player is this wide.
local PLAYER = 2

-- The lowest and highest corner of a piece, from the middle of the tower.
local function bounds(piece: PlantShapes.Piece): ({ number }, { number })
	local yaw = math.rad(piece.yaw)
	local at = { -math.sin(yaw) * piece.out, piece.y, -math.cos(yaw) * piece.out }
	local turn = PieceTurns.times(
		PieceTurns.turnY(piece.yaw),
		PieceTurns.times(
			PieceTurns.times(PieceTurns.turnX(piece.tilt), PieceTurns.turnZ(piece.roll)),
			PieceTurns.turnY(piece.spin or 0)
		)
	)
	local low, high = {}, {}
	for row = 1, 3 do
		local reach = 0
		for side = 1, 3 do
			reach += math.abs(turn[row][side]) * piece.size[side] / 2
		end
		low[row], high[row] = at[row] - reach, at[row] + reach
	end
	return low, high
end

local function forEachPiece(visit: (piece: PlantShapes.Piece, name: string) -> ())
	for _, models in { SirenTowerShape.loose, SirenTowerShape.joined } do
		for name, model in models do
			for _, piece in model do
				visit(piece, name)
			end
		end
	end
end

local function isInsideFence(x: number, z: number): boolean
	local place = SirenTower.place()
	return math.abs(x - place.x) <= rule.fenceDistance
		and math.abs(z - place.z) <= rule.fenceDistance
end

return {
	["the siren tower stands on the highest point of the island"] = function()
		local place = SirenTower.place()
		assert(place.x == Config.mountain.x and place.z == Config.mountain.z, "not on the peak")
		for x = -Config.coast.radius, Config.coast.radius, 20 do
			for z = -Config.coast.radius, Config.coast.radius, 20 do
				local height = Shape.heightAt(x, z)
				assert(height <= place.y, `{x}, {z} is {height} high, above the tower's {place.y}`)
			end
		end
	end,

	["the siren tower is tall, and light enough for phones"] = function()
		local top, parts = 0, 0
		forEachPiece(function(piece)
			local _, high = bounds(piece)
			top = math.max(top, high[2])
			for _, side in piece.size do
				assert(side >= 0.05, "a piece is too thin for Roblox")
			end
		end)
		assert(top >= 60 and top <= 90, `it is {top} studs tall`)
		for _, model in SirenTowerShape.loose do
			parts += #model
		end
		for name, model in SirenTowerShape.joined do
			assert(#model > 1 and #model <= 60, `{name} has {#model} pieces`)
			parts += 1
		end
		for name, model in SirenFence.models do
			assert(#model > 1 and #model <= 60, `{name} has {#model} pieces`)
		end
		-- The block, and one part for each sign's words.
		parts += #SirenFence.panels() + #SirenFence.signs() + 1
		assert(parts <= 150, `it has {parts} parts`)
	end,

	["every foot of the siren tower reaches into the ground"] = function()
		local place = SirenTower.place()
		local feet = SirenTowerShape.loose.Feet
		assert(#feet == 4, `it has {#feet} feet`)
		for index, piece in feet do
			local low, high = bounds(piece)
			for _, x in { low[1], high[1] } do
				for _, z in { low[3], high[3] } do
					local ground = Shape.heightAt(place.x + x, place.z + z) - place.y
					assert(low[2] < ground - 1.5, `foot {index} hangs above the ground`)
					assert(high[2] > ground + 0.5, `foot {index} is under the ground`)
				end
			end
		end
	end,

	["the fence follows the ground, and has no gap"] = function()
		local place = SirenTower.place()
		local panels = SirenFence.panels()
		local half = SirenFence.PANEL_WIDTH / 2
		local corners: { [string]: number } = {}
		for _, panel in panels do
			local yaw = math.rad(panel.yaw)
			for _, side in { -1, 1 } do
				local x, z =
					panel.x + math.cos(yaw) * half * side, panel.z - math.sin(yaw) * half * side
				local ground = Shape.heightAt(place.x + x, place.z + z) - place.y
				assert(
					panel.y - SirenFence.DEPTH < ground - 0.5,
					`a gap under the fence at {x}, {z}`
				)
				assert(panel.y + SirenFence.HEIGHT > ground + 6, `the fence is low at {x}, {z}`)
				local key = `{math.round(x * 10)}:{math.round(z * 10)}`
				corners[key] = (corners[key] or 0) + 1
			end
		end
		local count = 0
		for key, ends in corners do
			count += 1
			assert(ends == 2, `the fence is open at {key}`)
		end
		assert(count == #panels, `{count} posts for {#panels} panels`)
	end,

	["every side of the fence has signs that players can read from outside"] = function()
		local bySide: { [number]: number } = {}
		local far = rule.fenceDistance
		for _, sign in SirenFence.signs() do
			bySide[sign.yaw] = (bySide[sign.yaw] or 0) + 1
			-- The words are on the side that faces away from the tower.
			local yaw = math.rad(sign.yaw)
			local outX, outZ = math.sin(yaw), math.cos(yaw)
			assert(sign.x * outX + sign.z * outZ > far, "a sign is behind the fence")
			local place = SirenTower.place()
			local ground = Shape.heightAt(place.x + sign.x, place.z + sign.z) - place.y
			local above = sign.y - ground
			assert(above > 3 and above < 7, `a sign is {above} above the ground`)
		end
		for _, yaw in { 0, 90, 180, 270 } do
			assert((bySide[yaw] or 0) >= 2, `side {yaw} has too few signs`)
		end
		assert(SirenFence.WORDS == "BAWAL PUMASOK")
	end,

	["an invisible block fills the fence, so nobody gets in, climbs or shelters"] = function()
		local block = SirenTower.block()
		local place = SirenTower.place()
		local halfWide, halfHigh = block.size[1] / 2, block.size[2] / 2
		assert(block.size[1] == block.size[3], "it isn't square")
		assert(halfWide >= rule.fenceDistance, "there is room between the block and the fence")
		local bottom, top = block.y - halfHigh, block.y + halfHigh
		for x = -halfWide, halfWide, 1 do
			for z = -halfWide, halfWide, 1 do
				local ground = Shape.heightAt(place.x + x, place.z + z) - place.y
				assert(bottom < ground - 2, `players can crawl under it at {x}, {z}`)
			end
		end
		-- Whatever is over a player's head would be a roof, so all of the tower is inside the block.
		forEachPiece(function(piece, name)
			local low, high = bounds(piece)
			for _, side in { 1, 3 } do
				assert(low[side] > -halfWide and high[side] < halfWide, `{name} sticks out`)
			end
			assert(high[2] < top - JUMP, `{name} is above the block`)
		end)
		-- The highest house that could ever stand next to it doesn't come near the top.
		assert(top > 100 + 4 * JUMP, "players could build up to its top")
	end,

	["nobody can build near the siren tower"] = function()
		local place = SirenTower.place()
		for angle = 0, 345, 15 do
			local x, z = math.sin(math.rad(angle)), math.cos(math.rad(angle))
			for _, distance in { 0, 10, rule.fenceDistance, rule.noBuildRadius - 1 } do
				local at = { x = place.x + x * distance, z = place.z + z * distance }
				for _, above in { 0, 30, 90 } do
					assert(
						not Zones.canBuildAt(at.x, Shape.heightAt(at.x, at.z) + above, at.z),
						`{distance} studs away, {above} up`
					)
				end
			end
			local out = rule.noBuildRadius + 5
			local farX, farZ = place.x + x * out, place.z + z * out
			assert(Zones.canBuildAt(farX, Shape.heightAt(farX, farZ), farZ), `at {out} studs`)
		end
		-- The corners of the fence are further away than its sides.
		local corner = rule.fenceDistance * math.sqrt(2)
		assert(rule.noBuildRadius > corner + 5, "a house could touch the fence")
	end,

	["the siren tower is no shelter: only pieces of a house make a place indoors"] = function()
		-- One square of floor and roof, with the tower's fence where a wall is missing.
		local pieces: { [string]: Grid.Slot } = {}
		for _, slot in
			{
				{ kind = "Floor", x = 0, z = 0, storey = 1 },
				{ kind = "Roof", x = 0, z = 0, storey = 1 },
			} :: { any }
		do
			pieces[Grid.key(slot)] = slot
		end
		assert(next(Rooms.indoors(pieces)) == nil, "indoors without walls")
		local place = SirenTower.place()
		for above = 0, 80, 4 do
			assert(not Cave.contains(place.x, place.y + above, place.z), "it counts as a cave")
		end
		assert(Zones.areaAt(place.x, place.z) == "Bundok", "the wind isn't the strongest there")
	end,

	["nothing that players need is inside the fence"] = function()
		for index, spawnPlace in Spawns.all() do
			assert(not isInsideFence(spawnPlace.x, spawnPlace.z), `spawn {index}`)
		end
		for seed = 1, 10 do
			for _, kind in ResourceSpots.kinds do
				for _, spot in ResourceSpots.pick(kind, seed * 7717) do
					assert(not SirenTower.isFenced(spot.x, spot.z), `{kind} is inside the fence`)
				end
			end
		end
		local shopTrail, caveTrail = Config.shop.trail, Config.cave.trail
		for name, path in { shop = shopTrail, cave = caveTrail, yard = Config.cave.yard.path } do
			local place = SirenTower.place()
			local gap = Shape.distanceToPath(path, place.x, place.z)
			assert(gap > rule.noBuildRadius, `the path to the {name} is {gap} away`)
		end
		for index, area in Config.landslides.areas do
			local place = SirenTower.place()
			local gap = Shape.distance(place.x, place.z, area.x, area.z)
			assert(gap > Config.landslides.size, `landslide {index} is {gap} away`)
		end
	end,

	["no plants or rocks stand in the fence, but grass grows around it"] = function()
		local place = SirenTower.place()
		local cellX, cellZ = Scenery.cellAt(place.x, place.z)
		local around = 0
		for x = cellX - 2, cellX + 2 do
			for z = cellZ - 2, cellZ + 2 do
				for _, plant in Scenery.plantsIn(x, z) do
					assert(not SirenTower.isFenced(plant.x, plant.z), `a {plant.kind} is inside`)
					around += 1
				end
			end
		end
		assert(around > 200, `only {around} plants near the tower`)
		assert(SirenTower.isFenced(place.x + rule.fenceDistance + 1, place.z), "right outside")
		assert(not SirenTower.isFenced(place.x + rule.fenceDistance + PLAYER + 1, place.z))
	end,

	["the carnation never grows inside the fence"] = function()
		assert(not Carnation.canStandAt(Config.mountain.x + 5, Config.mountain.z + 5), "inside")
		assert(Carnation.canStandAt(Config.mountain.x + 40, Config.mountain.z), "on the peak")
	end,

	["the siren is heard on every beach, and is louder near the tower"] = function()
		local place = SirenTower.place()
		local softest = 1
		for index, spawnPlace in Spawns.all() do
			local flat = Shape.distance(place.x, place.z, spawnPlace.x, spawnPlace.z)
			local loud = SirenTower.loudness(math.sqrt(flat ^ 2 + place.y ^ 2))
			assert(loud >= 0.5, `spawn {index} only hears {loud}`)
			softest = math.min(softest, loud)
		end
		assert(softest < 0.75, "it is as loud on the beach as next to the tower")
		assert(SirenTower.loudness(50) == 1)
		assert(SirenTower.loudness(rule.silentDistance + 1) == 0)
	end,

	["the siren rises and falls"] = function()
		local lowest, highest = math.huge, 0
		local before = SirenTower.sound(1, 0)
		for seconds = 0, rule.waveSeconds * 2, 0.05 do
			local speed, volume = SirenTower.sound(1, seconds)
			assert(volume == rule.sirenVolume, `volume {volume}`)
			assert(math.abs(speed - before) < 0.05, "the tone jumps")
			before = speed
			lowest, highest = math.min(lowest, speed), math.max(highest, speed)
		end
		assert(math.abs(lowest - rule.lowSpeed) < 0.01, `lowest {lowest}`)
		assert(math.abs(highest - rule.highSpeed) < 0.01, `highest {highest}`)
	end,

	["the siren gets going, runs out and is then silent, also for someone who joins late"] = function()
		local level = 0
		for _ = 1, math.ceil(rule.windSeconds / 0.1) + 1 do
			level = SirenTower.nextLevel(level, true, 0.1)
		end
		assert(level == 1, `it reached {level}`)
		level = SirenTower.nextLevel(level, false, 0.1)
		assert(level > 0 and level < 1, "it stops at once")
		local halfSpeed, halfVolume = SirenTower.sound(0.5, 3)
		local speed = SirenTower.sound(1, 3)
		assert(halfSpeed < speed and halfSpeed > 0, "the tone doesn't drop")
		assert(halfVolume < rule.sirenVolume, "it doesn't get quieter")
		for _ = 1, math.ceil(rule.windSeconds / 0.1) + 1 do
			level = SirenTower.nextLevel(level, false, 0.1)
		end
		local _, volume = SirenTower.sound(level, 3)
		assert(level == 0 and volume == 0, "it never gets silent")
	end,

	["the red light blinks from the siren until the typhoon is over"] = function()
		local function changes(state: string): number
			local count, before = 0, SirenTower.isLightOn(state, 0)
			for seconds = 0, 20, 0.05 do
				local isOn = SirenTower.isLightOn(state, seconds)
				count += if isOn ~= before then 1 else 0
				before = isOn
			end
			return count
		end
		assert(changes("Calm") == 0 and SirenTower.isLightOn("Calm", 0), "it blinks on a calm day")
		assert(changes("Siren") > changes("Typhoon"), "the siren doesn't blink the fastest")
		assert(changes("Typhoon") > 5 and changes("Eye") > 5, "it is still in the typhoon")
	end,

	["there is room for many houses around the tower on the peak"] = function()
		-- A house of 3 by 3 squares, with the gap that other houses must keep.
		local HOUSE, STEP = 24, 24 + 12
		local peak = Config.mountain
		local houses = 0
		for x = peak.x - 3 * STEP, peak.x + 3 * STEP, STEP do
			for z = peak.z - 3 * STEP, peak.z + 3 * STEP, STEP do
				local lowest, highest, isAllowed = math.huge, -math.huge, true
				for dx = -HOUSE / 2, HOUSE / 2, 8 do
					for dz = -HOUSE / 2, HOUSE / 2, 8 do
						local y = Shape.heightAt(x + dx, z + dz)
						lowest, highest = math.min(lowest, y), math.max(highest, y)
						isAllowed = isAllowed and Zones.canBuildAt(x + dx, y, z + dz)
					end
				end
				if isAllowed and highest - lowest < 8 and lowest > 220 then
					houses += 1
				end
			end
		end
		assert(houses >= 10, `only {houses} houses fit`)
	end,
}
