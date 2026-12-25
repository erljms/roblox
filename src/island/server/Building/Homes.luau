--!strict
-- Finds where people are inside houses, and where a team's home is.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Grid = require(ReplicatedStorage.Shared.Building.Grid)
local Rooms = require(ReplicatedStorage.Shared.Building.Rooms)

local Houses = require(script.Parent.Houses)

local Homes = {}

-- From the middle of a floor to the middle of a player who stands on it.
local HOME_HEIGHT = 3.5

function Homes.isIndoors(position: Vector3): boolean
	for _, house in Houses.all() do
		local x, z, storey = Grid.cellAt(house.place, position.X, position.Y, position.Z)
		if house.indoors[Rooms.cellKey(x, z, storey)] then
			return true
		end
	end
	return false
end

-- Where to put someone who comes home: indoors if possible, otherwise on any floor.
function Homes.home(id: number): CFrame?
	local house = Houses.get(id)
	if house == nil then
		return nil
	end
	local best: Grid.Slot? = nil
	for _, slot in house.slots do
		if slot.kind == "Floor" then
			best = best or slot
			if house.indoors[Rooms.cellKey(slot.x, slot.z, slot.storey)] then
				best = slot
				break
			end
		end
	end
	if best == nil then
		return nil
	end
	local at = Grid.toWorld(house.place, best)
	return CFrame.new(at.x, at.y + HOME_HEIGHT, at.z)
end

return Homes
