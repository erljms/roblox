--!strict
-- Grows the grass, flowers and ferns around the camera, and leans the nearest ones with the wind. They
-- exist only on this player's screen, so the server never has to handle them.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Scenery"))
local GraphicsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Graphics"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local Rules = Shared:WaitForChild("Island")
local PlantCopy = require(Rules:WaitForChild("PlantCopy"))
local Plants = require(Rules:WaitForChild("Plants"))
local Scenery = require(Rules:WaitForChild("Scenery"))
local HouseCover = require(script.Parent:WaitForChild("HouseCover"))
local Weather = require(script.Parent.Parent:WaitForChild("Typhoon"):WaitForChild("Weather"))

-- The server shares the models when the island is finished, which takes a while.
local MODELS_WAIT = 180
local GROUND_SEARCH = 8
-- New squares before the far ones are cleaned up again, or a player who keeps running would collect them.
local MOST_NEW_CELLS = 20
-- Squares with their middle this many squares away or less are checked for houses all the time.
local NEAR_CELLS = 1.5
-- Still rocks and shells look wrong when they lean.
local STIFF = {
	Pebbles = true,
	Shells = true,
	Milflores = true,
	Bush = true,
	GrassRock = true,
	MossSlab = true,
	MossRock = true,
	SmallStones = true,
	MediumStones = true,
	LargeStones = true,
	Foam = true,
	StagCoral = true,
	RoseCoral = true,
	TubeCoral = true,
	ChimneyCoral = true,
	FanCoral = true,
	BrainCoral = true,
	FingerCoral = true,
	ReefRock = true,
	SeaRock = true,
}

type Box = { place: CFrame, size: Vector3 }
type Plant = {
	model: PVInstance,
	place: CFrame,
	stiff: boolean,
	hidden: boolean,
	-- Lies on the water of the river.
	floats: boolean,
	-- The box around a solid rock. Nil for everything else.
	box: Box?,
}
type Cell = { plants: { Plant }, floating: { Plant }, x: number, z: number }
-- Large plants are shown further away than small ones, so each kind has squares of its own.
type Layer = {
	isLarge: boolean,
	viewDistance: number,
	cells: { [string]: Cell },
	checkedKey: string?,
}

local models = ReplicatedStorage:WaitForChild("PlantModels", MODELS_WAIT)
if models == nil then
	return
end

-- Low graphics show plants as near as phones do. What is further away goes away by itself.
local function isLight(): boolean
	return DeviceSpeed.isPhone() or Graphics.isLow()
end
local cellSize = Config.plants.cellSize

local folder = Instance.new("Folder")
folder.Name = "Scenery"
folder.Parent = Workspace

local onlyTerrain = RaycastParams.new()
onlyTerrain.FilterType = Enum.RaycastFilterType.Include
onlyTerrain.FilterDescendantsInstances = { Workspace.Terrain }
onlyTerrain.IgnoreWater = true

HouseCover.start(folder)

local layers: { Layer } = {
	{
		isLarge = true,
		viewDistance = Config.plants.distance,
		cells = {},
		checkedKey = nil,
	},
	{
		isLarge = false,
		viewDistance = Config.plants.smallDistance,
		cells = {},
		checkedKey = nil,
	},
}
local swaying: { Plant } = {}

local function setDistances()
	local plants = Config.plants
	layers[1].viewDistance = if isLight() then plants.phoneDistance else plants.distance
	layers[2].viewDistance = if isLight() then plants.phoneSmallDistance else plants.smallDistance
end
setDistances()
Graphics.changed:connect(setDistances)

local function boxAround(model: PVInstance): Box?
	if model:IsA("Model") then
		local place, size = model:GetBoundingBox()
		return { place = place, size = size }
	elseif model:IsA("BasePart") then
		return { place = model.CFrame, size = model.Size }
	end
	return nil
end

local function isCovered(place: CFrame, box: Box?, floats: boolean): boolean
	if floats then
		-- Foam on the river would hang in the middle of a flood.
		local floodY = Weather.floodY()
		if floodY and floodY > place.Position.Y + Config.river.ringUnder then
			return true
		end
	end
	return HouseCover.isUnder(place.Position)
		or (box ~= nil and HouseCover.isTouching(box.place, box.size))
end

local function growCell(cellX: number, cellZ: number, isLarge: boolean): Cell
	local plants: { Plant } = {}
	local floating: { Plant } = {}
	local startedAt = os.clock()
	for _, plant in Scenery.plantsIn(cellX, cellZ) do
		if (Config.plants.largeKinds[plant.kind] == true) ~= isLarge then
			continue
		end
		if os.clock() - startedAt > Config.plants.growBudget then
			task.wait()
			startedAt = os.clock()
		end
		local template = models:FindFirstChild(plant.kind)
		if template == nil then
			continue
		end
		-- The real ground is a little smoother than the plan.
		local planned = Vector3.new(plant.x, plant.y, plant.z)
		local hit = if plant.floats
			then nil
			else Workspace:Raycast(
				planned + Vector3.new(0, GROUND_SEARCH, 0),
				Vector3.new(0, -2 * GROUND_SEARCH, 0),
				onlyTerrain
			)
		local place = CFrame.new(if hit then hit.Position else planned)
			* CFrame.Angles(0, plant.turn, 0)
		local model = PlantCopy.make(template :: PVInstance, place, plant.scale)
		local box = if Plants.solid[plant.kind] then boxAround(model) else nil
		local floats = plant.floats == true
		local hidden = isCovered(place, box, floats)
		model.Parent = if hidden then nil else folder
		local grown: Plant = {
			model = model,
			place = place,
			stiff = STIFF[plant.kind] == true or not model:IsA("BasePart"),
			hidden = hidden,
			floats = floats,
			box = box,
		}
		table.insert(plants, grown)
		if floats then
			table.insert(floating, grown)
		end
	end
	return {
		plants = plants,
		floating = floating,
		x = (cellX + 0.5) * cellSize,
		z = (cellZ + 0.5) * cellSize,
	}
end

local function flatDistance(cell: Cell, position: Vector3): number
	return math.sqrt((cell.x - position.X) ^ 2 + (cell.z - position.Z) ^ 2)
end

local function removeFarCells(layer: Layer, position: Vector3)
	for key, cell in layer.cells do
		-- A little further than where they appear, so walking back and forth doesn't rebuild them.
		if flatDistance(cell, position) > layer.viewDistance + cellSize then
			for _, plant in cell.plants do
				plant.model:Destroy()
			end
			layer.cells[key] = nil
		end
	end
end

-- Adds the nearest missing square. One at a time, so the game never stutters.
local function growNearest(layer: Layer, position: Vector3): boolean
	local cells, viewDistance = layer.cells, layer.viewDistance
	local middleX, middleZ = Scenery.cellAt(position.X, position.Z)
	local reach = math.ceil(viewDistance / cellSize)
	local bestX, bestZ, bestDistance = 0, 0, viewDistance
	for x = middleX - reach, middleX + reach do
		for z = middleZ - reach, middleZ + reach do
			if cells[`{x},{z}`] == nil then
				local distance = math.sqrt(
					((x + 0.5) * cellSize - position.X) ^ 2
						+ ((z + 0.5) * cellSize - position.Z) ^ 2
				)
				if distance < bestDistance then
					bestX, bestZ, bestDistance = x, z, distance
				end
			end
		end
	end
	if bestDistance >= viewDistance then
		return false
	end
	cells[`{bestX},{bestZ}`] = growCell(bestX, bestZ, layer.isLarge)
	return true
end

-- Hides plants where someone built a house, and brings them back when it is gone.
local function check(plants: { Plant })
	for _, plant in plants do
		local covered = isCovered(plant.place, plant.box, plant.floats)
		if covered ~= plant.hidden then
			plant.hidden = covered
			plant.model.Parent = if covered then nil else folder
		end
	end
end

local function pickSwaying(position: Vector3)
	local most = if DeviceSpeed.isPhone() then Config.sway.phoneMost else Config.sway.most
	most = math.ceil(most * Graphics.share(GraphicsConfig.low.sway))
	local reach = Config.sway.distance
	local picked: { Plant } = {}
	if not GuiService.ReducedMotionEnabled then
		-- Large plants are too stiff to lean.
		for _, cell in layers[2].cells do
			if flatDistance(cell, position) > reach + cellSize then
				continue
			end
			for _, plant in cell.plants do
				if #picked >= most then
					break
				end
				if
					not plant.stiff
					and not plant.hidden
					and (plant.place.Position - position).Magnitude < reach
				then
					table.insert(picked, plant)
				end
			end
		end
	end
	swaying = picked
end

local function sway(now: number)
	local wind = Workspace.GlobalWind
	local strength = wind.Magnitude
	if #swaying == 0 or strength < 0.1 then
		return
	end
	-- Leaning is a turn around the line across the wind.
	local axis = Vector3.yAxis:Cross(wind / strength)
	if axis.Magnitude < 0.1 then
		return
	end
	axis = axis.Unit
	local calm = Vector3.new(Config.wind.calm.x, 0, Config.wind.calm.z).Magnitude
	local most = math.rad(Config.sway.angle) * math.min(strength / calm, 4)

	local parts: { BasePart } = {}
	local places: { CFrame } = {}
	for index, plant in swaying do
		local position = plant.place.Position
		-- Each plant is a bit behind its neighbor, so the wind seems to roll over the grass.
		local wave = math.sin(now * Config.sway.speed + (position.X + position.Z) * 0.12)
		local lean = CFrame.fromAxisAngle(axis, most * (0.5 + 0.5 * wave))
		local part = plant.model :: BasePart
		parts[index] = part
		places[index] = CFrame.new(position)
			* lean
			* plant.place.Rotation
			* part.PivotOffset:Inverse()
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

local sinceSway = 0
RunService.Heartbeat:Connect(function(delta)
	sinceSway += delta
	if sinceSway >= Config.sway.updateSeconds then
		sinceSway = 0
		sway(os.clock())
	end
end)

local function checkSomeHouses(layer: Layer, position: Vector3)
	-- Squares next to the player every time, so grass doesn't stick through a floor they just built.
	local cells = layer.cells
	for _, near in cells do
		if flatDistance(near, position) < NEAR_CELLS * cellSize then
			check(near.plants)
		else
			-- All the foam on the river, because a flood covers it everywhere at once.
			check(near.floating)
		end
	end
	-- The rest take turns, one each time, because plants far away are hard to see.
	local last = layer.checkedKey
	local key, cell = next(cells, if last and cells[last] then last else nil)
	layer.checkedKey = key
	if cell then
		check(cell.plants)
	end
end

while true do
	local camera = Workspace.CurrentCamera
	if camera then
		local position = camera.CFrame.Position
		for _, layer in layers do
			removeFarCells(layer, position)
			for _ = 1, MOST_NEW_CELLS do
				if not growNearest(layer, Workspace.CurrentCamera.CFrame.Position) then
					break
				end
				task.wait()
			end
			checkSomeHouses(layer, position)
		end
		pickSwaying(position)
	end
	task.wait(Config.plants.updateSeconds)
end
