--!strict
--!native
-- Which pieces of a house stand, and which have lost what held them up.

local Config = require("../Config/Building")
local Grid = require("./Grid")

export type Pieces = { [string]: Grid.Slot }

local Support = {}

local NEEDED = 2

-- `onGround` has the keys of the posts and floors that the ground holds up. Returns the keys that stand.
--
-- Works upward one storey at a time, because a piece only leans on the storey below it or its own floor.
function Support.standing(pieces: Pieces, onGround: { [string]: boolean }): { [string]: boolean }
	local standing: { [string]: boolean } = {}
	local byStorey: { [number]: { [string]: Grid.Slot } } = {}
	for storey = 0, Config.maxStoreys do
		byStorey[storey] = {}
	end
	for key, slot in pieces do
		byStorey[slot.storey][key] = slot
	end

	-- Posts and walls of one storey that hold up what's on top of a square.
	local function supportsBelow(x: number, z: number, storey: number): number
		local found = 0
		for _, key in
			{
				Grid.postKey(x, z, storey),
				Grid.postKey(x + 1, z, storey),
				Grid.postKey(x, z + 1, storey),
				Grid.postKey(x + 1, z + 1, storey),
				Grid.edgeKey(x, z, storey, "X"),
				Grid.edgeKey(x + 1, z, storey, "X"),
				Grid.edgeKey(x, z, storey, "Z"),
				Grid.edgeKey(x, z + 1, storey, "Z"),
			}
		do
			if standing[key] then
				found += 1
			end
		end
		return found
	end

	-- Floors or roofs that are all at one level. `storey` is the one that holds them up.
	local function settle(covers: { [string]: Grid.Slot }, storey: number)
		local held: { [string]: boolean } = {}
		for key, slot in covers do
			if onGround[key] or supportsBelow(slot.x, slot.z, storey) >= NEEDED then
				held[key] = true
				standing[key] = true
			end
		end
		-- One square past that can lean on it, but can't hold up another.
		for key, slot in covers do
			if held[key] then
				continue
			end
			for turn = 0, 3 do
				local alongX, alongZ = Grid.direction(turn)
				if held[Grid.floorKey(slot.x + alongX, slot.z + alongZ, storey + 1)] then
					standing[key] = true
					break
				end
			end
		end
	end

	local function isFloorStanding(x: number, z: number, storey: number): boolean
		local key = Grid.floorKey(x, z, storey)
		local slot = pieces[key]
		return slot ~= nil and slot.kind == "Floor" and standing[key] == true
	end

	for key, slot in byStorey[0] do
		if slot.kind == "Post" and onGround[key] then
			standing[key] = true
		end
	end

	for storey = 1, Config.maxStoreys do
		local floors: { [string]: Grid.Slot } = {}
		local roofs: { [string]: Grid.Slot } = {}
		for key, slot in byStorey[storey] do
			if slot.kind == "Floor" then
				floors[key] = slot
			elseif slot.kind == "Roof" then
				roofs[key] = slot
			end
		end

		settle(floors, storey - 1)
		for key, slot in byStorey[storey] do
			local x, z = slot.x, slot.z
			local stands = false
			if slot.kind == "Post" then
				stands = isFloorStanding(x, z, storey)
					or isFloorStanding(x - 1, z, storey)
					or isFloorStanding(x, z - 1, storey)
					or isFloorStanding(x - 1, z - 1, storey)
			elseif Grid.isWall(slot.kind) then
				local otherX, otherZ =
					if slot.side == "X" then x - 1 else x, if slot.side == "X" then z else z - 1
				stands = isFloorStanding(x, z, storey) or isFloorStanding(otherX, otherZ, storey)
			elseif slot.kind == "Stairs" or slot.kind == "Baul" then
				stands = isFloorStanding(x, z, storey)
			end
			if stands then
				standing[key] = true
			end
		end
		settle(roofs, storey)
	end

	for key, slot in byStorey[0] do
		if Grid.isLadder(slot) and isFloorStanding(slot.x, slot.z, 1) then
			standing[key] = true
		end
	end
	return standing
end

return Support
