--!strict
-- What a spot looks like: an invisible part to walk into, with the tree, rock or plant inside it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local ChipShapes = require(ReplicatedStorage.Shared.Resources.ChipShapes)
local PlantCopy = require(ReplicatedStorage.Shared.Island.PlantCopy)
local Plants = require(ReplicatedStorage.Shared.Island.Plants)
local SeaCreatures = require(ReplicatedStorage.Shared.Island.SeaCreatures)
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
-- What gets smaller in a tree that someone is cutting. The rest of the tree stays as it is.
local TRUNK = "Trunk"

local templates: Folder
-- Look -> the models for each stage of taking pieces out of it.
local stages: { [string]: { PVInstance } } = {}
-- Look -> a tree without its trunk.
local rests: { [string]: PVInstance } = {}

local function makeStages()
	for look, models in ChipShapes.thinned do
		local named: { [string]: Plants.Model } = {}
		for stage, model in models do
			named[tostring(stage)] = model
		end
		local folder = PlantModels.build(named)
		local list: { PVInstance } = {}
		for stage = 1, #models do
			list[stage] = folder:FindFirstChild(tostring(stage)) :: PVInstance
		end
		stages[look] = list
	end
	for look, carving in ChipShapes.carvings do
		local list = PlantModels.carve(look, carving.body, carving.bites)
		if #list == 0 then
			continue
		end
		if carving.rest then
			rests[look] =
				PlantModels.build({ [look] = carving.rest }):FindFirstChild(look) :: PVInstance
		end
		stages[look] = (list :: any) :: { PVInstance }
	end
end

function SpotModels.start()
	local startedAt = os.clock()
	templates = PlantModels.build(Plants.markers)
	if Debug.enabled then
		print(string.format("Resource models made in %.1f seconds", os.clock() - startedAt))
	end
	-- Takes a few seconds more, and nobody has to wait for it. Until then things only look untouched.
	task.spawn(makeStages)
end

-- Which model a spot gets.
function SpotModels.lookOf(kind: string, id: number, place: CFrame, scale: number): string
	if kind == "Kahoy" then
		return TreePlants.kindFor(place.Y, scale)
	elseif kind == "Fish" then
		return SeaCreatures.pick(id, place.X, place.Y, place.Z)
	end
	return kind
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

function SpotModels.make(kind: string, look: string, place: CFrame, scale: number): BasePart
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

local function replace(parent: Instance, name: string, new: PVInstance)
	local old = parent:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	new.Name = name
	new.Parent = parent
end

-- Shows that only `left` of `total` pieces are still there. `facing` is how far a tree's trunk turns, in
-- radians, so its notch is on the side of the player who began.
function SpotModels.chip(
	root: BasePart,
	look: string,
	place: CFrame,
	scale: number,
	left: number,
	total: number,
	facing: number
)
	local list = stages[look]
	if list == nil then
		return
	end
	local stage = ChipShapes.stageFor(left, total, #list)
	if stage == 0 then
		return
	end
	local rest = rests[look]
	if rest == nil then
		replace(root, PLANT, PlantCopy.make(list[stage], place, scale))
		return
	end
	local tree = root:FindFirstChild(PLANT)
	if tree == nil or tree:FindFirstChild(TRUNK) == nil then
		local new = PlantCopy.make(rest, place, scale)
		replace(root, PLANT, new)
		tree = new
	end
	local turned = place * CFrame.Angles(0, facing, 0)
	replace(tree :: Instance, TRUNK, PlantCopy.make(list[stage], turned, scale))
end

-- A used-up tree leaves a stump, which doesn't stop anyone from building. The rest just disappears.
function SpotModels.useUp(root: BasePart, look: string, place: CFrame, scale: number)
	root.CanCollide = false
	root.CanQuery = false
	local stump = TreePlants.stumps[look]
	if stump then
		setPlant(root, stump, place, scale)
	else
		root:ClearAllChildren()
	end
end

return SpotModels
