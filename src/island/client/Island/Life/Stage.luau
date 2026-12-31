--!strict
-- What all the small animals share: their parts, one place where everything is moved at once, and what the player and
-- the weather are doing.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local PlantCopy = require(Shared:WaitForChild("Island"):WaitForChild("PlantCopy"))
local SkyRules = require(Shared:WaitForChild("Survival"):WaitForChild("Sky"))
local HouseCover = require(script.Parent.Parent:WaitForChild("HouseCover"))
local Weather = require(script.Parent.Parent.Parent:WaitForChild("Typhoon"):WaitForChild("Weather"))

local Stage = {}

-- The server joins the models after the island is finished, which takes a while.
local MODELS_WAIT = 240
local GROUND_SEARCH = 9

-- Parts can't be hidden cheaply, so unused ones wait far below the island.
Stage.away = CFrame.new(0, -400, 0)
Stage.random = Random.new()

local isPhone = DeviceSpeed.isPhone()
local folder = Instance.new("Folder")
folder.Name = "Life"
folder.Parent = Workspace

local onlyTerrain = RaycastParams.new()
onlyTerrain.FilterType = Enum.RaycastFilterType.Include
onlyTerrain.FilterDescendantsInstances = { Workspace.Terrain }
onlyTerrain.IgnoreWater = true

local parts: { BasePart } = {}
local places: { CFrame } = {}
-- So parts that stay away aren't moved every frame.
local isAway: { [BasePart]: boolean } = {}

function Stage.part(size: Vector3, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = material or Enum.Material.SmoothPlastic
	part.Size = size
	part.Color = color
	part.CFrame = Stage.away
	part.Parent = folder
	isAway[part] = true
	return part
end

-- Waits for the models. Nil when the server couldn't make them.
function Stage.waitForModels(): Instance?
	return ReplicatedStorage:WaitForChild("LifeModels", MODELS_WAIT)
end

-- A copy of an animal from LifeShapes. Nil when it couldn't be joined, because loose parts are too slow to move.
function Stage.copy(name: string, scale: number): BasePart?
	local models = ReplicatedStorage:FindFirstChild("LifeModels")
	local template = models and models:FindFirstChild(name)
	if template == nil or not template:IsA("BasePart") then
		return nil
	end
	local part = PlantCopy.make(template, Stage.away, scale) :: BasePart
	part.Parent = folder
	isAway[part] = true
	return part
end

-- Everything that is moved in a frame goes to its place together, in finish().
function Stage.move(part: BasePart, place: CFrame)
	isAway[part] = nil
	table.insert(parts, part)
	-- Joined models have their pivot at the bottom instead of in the middle.
	table.insert(places, place * part.PivotOffset:Inverse())
end

function Stage.hide(part: BasePart)
	if not isAway[part] then
		isAway[part] = true
		table.insert(parts, part)
		table.insert(places, Stage.away)
	end
end

function Stage.finish()
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(places)
	end
end

-- Two wings that turn around the body between them. `flap` is an angle.
function Stage.moveWings(left: BasePart, right: BasePart, body: CFrame, flap: number)
	local half = left.Size.X / 2
	Stage.move(left, body * CFrame.Angles(0, 0, -flap) * CFrame.new(-half, 0, 0))
	Stage.move(right, body * CFrame.Angles(0, 0, flap) * CFrame.new(half, 0, 0))
end

-- How many are made, and how many are shown now that the player may have chosen low graphics.
function Stage.amount(normal: number, phone: number): number
	return if isPhone or Graphics.isLow() then phone else normal
end

function Stage.around(center: Vector3, nearest: number, farthest: number): (number, number)
	local angle = Stage.random:NextNumber(0, 2 * math.pi)
	local distance = Stage.random:NextNumber(nearest, farthest)
	return center.X + math.cos(angle) * distance, center.Z + math.sin(angle) * distance
end

function Stage.between(range: { number }): number
	return Stage.random:NextNumber(range[1], range[2])
end

-- The real ground, which is a bit smoother than the plan. Nil where it isn't loaded.
function Stage.groundAt(x: number, plannedY: number, z: number): Vector3?
	local hit = Workspace:Raycast(
		Vector3.new(x, plannedY + GROUND_SEARCH, z),
		Vector3.new(0, -2 * GROUND_SEARCH, 0),
		onlyTerrain
	)
	return if hit then hit.Position else nil
end

-- True under a house or a landmark.
function Stage.isIndoors(position: Vector3): boolean
	return HouseCover.isUnder(position)
end

function Stage.player(): Vector3?
	local character = Players.LocalPlayer.Character
	return if character then character:GetPivot().Position else nil
end

function Stage.isNear(position: Vector3, distance: number): boolean
	local player = Stage.player()
	return player ~= nil and (player - position).Magnitude < distance
end

-- Animals feel a typhoon coming, and stay away until the water is gone.
function Stage.isCalm(): boolean
	local state = Weather.state()
	return (state == "Calm" or state == "Drought" or state == "DroughtWarning")
		and Weather.floodY() == nil
end

-- From 0 at night to 1 in the day.
function Stage.daylight(): number
	return SkyRules.daylight(Lighting.ClockTime)
end

return Stage
