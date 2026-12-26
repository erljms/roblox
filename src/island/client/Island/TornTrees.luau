--!strict
-- Trees that lost a branch in strong wind. This player's screen hides the parts of the tree and shows a damaged copy
-- in the same model. The server doesn't know about it, so the tree gives the same Kahoy. When someone starts to
-- chop, the server puts another model there and the damaged one goes away with the old model.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Scenery"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local Messages = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))
local NumberStream = require(Shared:WaitForChild("Island"):WaitForChild("NumberStream"))
local PlantCopy = require(Shared:WaitForChild("Island"):WaitForChild("PlantCopy"))
local StormTrees = require(Shared:WaitForChild("Island"):WaitForChild("StormTrees"))
local TreePlants = require(Shared:WaitForChild("Island"):WaitForChild("TreePlants"))
local FlyingBranches = require(script.Parent:WaitForChild("FlyingBranches"))

type Torn = { plant: Model, copy: PVInstance }

local TornTrees = {}

local rule = Config.stormTrees
local NONE: { BasePart } = {}

-- Trees that are damaged right now, and the numbers of all trees that lost a branch in this storm. Trees load and
-- unload as the player walks around.
local torn: { [BasePart]: Torn } = {}
local broken: { [number]: boolean } = {}
local random = Random.new()

local function idOf(root: BasePart): number?
	local id = root:GetAttribute(Messages.spotId)
	return if type(id) == "number" then id else nil
end

-- The same trees for everyone.
local function canBreak(id: number): boolean
	local next = NumberStream.new(id * 7919 % 1000003)
	-- The first numbers of seeds that are close together look alike.
	for _ = 1, 3 do
		next()
	end
	return next() < rule.share
end

local function partsIn(instance: Instance): { BasePart }
	local parts: { BasePart } = {}
	if instance:IsA("BasePart") then
		table.insert(parts, instance)
	end
	for _, part in instance:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
		end
	end
	return parts
end

-- Shows the damaged tree. Returns its parts, or nothing when it can't be shown.
local function show(root: BasePart): ({ BasePart }, string?, number)
	local kind = StormTrees.kindOf(root.Size.X, root.Size.Y)
	local models = ReplicatedStorage:FindFirstChild("StormTreeModels")
	local plant = root:FindFirstChild("Plant")
	if kind == nil or models == nil or plant == nil or not plant:IsA("Model") then
		return NONE, nil, 1
	end
	local folder = models:FindFirstChild("Torn")
	local template = folder and folder:FindFirstChild(kind)
	if template == nil then
		return NONE, nil, 1
	end
	local scale = root.Size.Y / TreePlants.trunks[kind].height
	local place = root.CFrame * CFrame.new(0, -root.Size.Y / 2, 0)
	for _, part in partsIn(plant) do
		part.LocalTransparencyModifier = 1
	end
	local copy = PlantCopy.make(template :: PVInstance, place, scale)
	copy.Name = "Torn"
	copy.Parent = plant
	torn[root] = { plant = plant, copy = copy }
	return partsIn(copy), kind, scale
end

local function repair(root: BasePart)
	local tree = torn[root]
	torn[root] = nil
	if tree == nil then
		return
	end
	tree.copy:Destroy()
	for _, part in partsIn(tree.plant) do
		part.LocalTransparencyModifier = 0
	end
end

-- Call this for each tree in strong wind, every `seconds`. Returns the new parts if it just lost a branch.
function TornTrees.maybeBreak(root: BasePart, seconds: number): { BasePart }
	local id = idOf(root)
	if id == nil or broken[id] or not canBreak(id) then
		return NONE
	elseif random:NextNumber() > rule.perSecond * seconds then
		return NONE
	end
	local parts, kind, scale = show(root)
	if kind then
		broken[id] = true
		FlyingBranches.launch(kind, root.Position + Vector3.yAxis * root.Size.Y * 0.3, scale)
	end
	return parts
end

-- Shows the damage again on a tree that was unloaded for a while.
function TornTrees.again(root: BasePart): { BasePart }
	local id = idOf(root)
	if id == nil or not broken[id] or torn[root] or Graphics.isLow() then
		return NONE
	end
	local parts = show(root)
	return parts
end

local function isSeen(camera: Camera, root: BasePart): boolean
	local at = root.Position
	if (at - camera.CFrame.Position).Magnitude > rule.healDistance then
		return false
	end
	local _, bottom = camera:WorldToViewportPoint(at)
	local _, top = camera:WorldToViewportPoint(at + Vector3.yAxis * root.Size.Y)
	return bottom or top
end

-- Makes trees whole after the storm, when the player isn't looking. In low graphics at once.
function TornTrees.heal(camera: Camera, isWindy: boolean)
	local isLow = Graphics.isLow()
	if not isWindy then
		table.clear(broken)
	end
	for root, tree in torn do
		if not tree.copy:IsDescendantOf(Workspace) then
			-- It was chopped or unloaded.
			torn[root] = nil
		elseif isLow or (not isWindy and not isSeen(camera, root)) then
			repair(root)
		end
	end
end

return TornTrees
