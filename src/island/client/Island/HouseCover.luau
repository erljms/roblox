--!strict
-- Says which plants and decorative rocks a house or landmark covers, so they can be hidden instead of
-- sticking through it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Site = require(Shared:WaitForChild("Building"):WaitForChild("Site"))

local HouseCover = {}

-- Tall enough to notice the floor or roof of a house on top of a plant.
local HOUSE_SEARCH = 14
-- Enough for a few players on top of each other. Each one is several parts.
local MOST_MOVING_PARTS = 24
-- How far below a hit the search goes on. A ray skips the part it starts in.
local STEP = 0.05

local notPlants = RaycastParams.new()
notPlants.FilterType = Enum.RaycastFilterType.Exclude
notPlants.RespectCanCollide = true

local onlyHouses = OverlapParams.new()
onlyHouses.FilterType = Enum.RaycastFilterType.Include
onlyHouses.MaxParts = 1

-- `plants` is the folder with everything that may be hidden.
function HouseCover.start(plants: Folder)
	notPlants.FilterDescendantsInstances = { Workspace.Terrain, plants }
end

-- True under a house or a landmark, where grass would stick through the floor.
function HouseCover.isUnder(position: Vector3): boolean
	local from = position + Vector3.new(0, HOUSE_SEARCH, 0)
	for _ = 1, MOST_MOVING_PARTS do
		local hit = Workspace:Raycast(from, position - from, notPlants)
		if hit == nil then
			return false
		elseif hit.Instance.Anchored then
			return true
		end
		-- Players and animals move, and buildings don't. So look at what they stand on.
		from = hit.Position - Vector3.new(0, STEP, 0)
		if from.Y <= position.Y then
			return false
		end
	end
	return false
end

-- True when any piece of a house touches the box around a rock. A rock is wide, so a post or the edge of a
-- floor can cut through it without being above its middle.
function HouseCover.isTouching(place: CFrame, size: Vector3): boolean
	local houses = Workspace:FindFirstChild(Site.HOUSES)
	if houses == nil then
		return false
	end
	onlyHouses.FilterDescendantsInstances = { houses }
	return #Workspace:GetPartBoundsInBox(place, size, onlyHouses) > 0
end

return HouseCover
