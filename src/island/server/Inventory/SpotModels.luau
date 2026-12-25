--!strict
-- What a spot looks like: an invisible part to walk into, with the tree, rock or plant inside it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlantCopy = require(ReplicatedStorage.Shared.Island.PlantCopy)
local Plants = require(ReplicatedStorage.Shared.Island.Plants)
local TreePlants = require(ReplicatedStorage.Shared.Island.TreePlants)
local PlantModels = require(script.Parent.Parent.Island.PlantModels)

local SpotModels = {}

-- Width and height of what players bump into. Trees have theirs in TreePlants, and
-- kinds without any can be walked through.
local SOLID: { [string]: { width: number, height: number } } = {
	Bato = { width = 3.8, height = 2.6 },
	Iron = { width = 3.8, height = 2.6 },
}
local PLANT = "Plant"
-- The roots are a part of their own, so the outline around what a player can gather leaves them out.
local ROOTS = "Roots"

local templates: Folder

function SpotModels.start()
	templates = PlantModels.build(Plants.markers)
end

local function lookOf(kind: string, place: CFrame, scale: number): string
	return if kind == "Kahoy" then TreePlants.kindFor(place.Y, scale) else kind
end

local function setPlant(root: BasePart, name: string, place: CFrame, scale: number)
	root:ClearAllChildren()
	local roots = templates:FindFirstChild(name .. ROOTS)
	if roots then
		local copy = PlantCopy.make(roots :: PVInstance, place, scale)
		copy.Name = ROOTS
		copy.Parent = root
	end
	local plant = PlantCopy.make(templates:FindFirstChild(name) :: PVInstance, place, scale)
	plant.Name = PLANT
	plant.Parent = root
end

function SpotModels.make(kind: string, place: CFrame, scale: number): BasePart
	local look = lookOf(kind, place, scale)
	local solid = SOLID[look] or TreePlants.trunks[look]
	local width = if solid then solid.width * scale else 1
	local height = if solid then solid.height * scale else 1

	local root = Instance.new("Part")
	root.Name = kind
	root.Size = Vector3.new(width, height, width)
	root.CFrame = place * CFrame.new(0, height / 2, 0)
	root.Transparency = 1
	root.Anchored = true
	root.CanTouch = false
	root.CastShadow = false
	-- Building checks CanCollide to see if something is in the way.
	root.CanCollide = solid ~= nil
	root.CanQuery = solid ~= nil
	setPlant(root, look, place, scale)
	return root
end

-- A used-up tree leaves a stump, which doesn't stop anyone from building. The rest just disappears.
function SpotModels.useUp(root: BasePart, kind: string, place: CFrame, scale: number)
	root.CanCollide = false
	root.CanQuery = false
	if kind == "Kahoy" then
		setPlant(root, TreePlants.stumps[lookOf(kind, place, scale)], place, scale)
	else
		root:ClearAllChildren()
	end
end

return SpotModels
