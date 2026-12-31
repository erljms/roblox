--!strict
-- Schools of fish, rays and seahorses in the sea, and the swimming of the fish that players can catch. All of
-- it exists only on this player's screen and is moved by one loop.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Scenery"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Rules = Shared:WaitForChild("Island")
local PlantCopy = require(Rules:WaitForChild("PlantCopy"))
local SeaCreatures = require(Rules:WaitForChild("SeaCreatures"))
local SeaSwim = require(Rules:WaitForChild("SeaSwim"))
local Shape = require(Rules:WaitForChild("Shape"))
local Messages = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))
local LowSea = require(script.Parent:WaitForChild("LowSea"))
local Weather = require(script.Parent.Parent:WaitForChild("Typhoon"):WaitForChild("Weather"))

type SchoolFish =
	{ part: BasePart, offset: Vector3, position: Vector3, facing: Vector3, lag: number }
type School = { fish: { SchoolFish }, swimmer: SeaSwim.Swimmer?, isScared: boolean }
type Animal = { part: BasePart, kind: string, speed: number, swimmer: SeaSwim.Swimmer? }
type Caught = { part: BasePart, middle: Vector3, offset: number }

-- The server shares the models when the island is finished, which takes a while.
local MODELS_WAIT = 180
local SCHOOL_KINDS = { "DalagangBukid", "Galunggong" }
-- Parts can't be hidden cheaply, so unused ones wait far below the island.
local AWAY = CFrame.new(0, -400, 0)
-- Half the size of a school: sideways, up and along.
local SCHOOL_SIZE = Vector3.new(3.4, 1.8, 4.6)
local LOOK_SECONDS = 1
-- A long frame would make everything jump.
local LONGEST_STEP = 0.1
local SCARED_TURN = 4
-- Fish that can be caught stay this far under a low sea.
local UNDER_SURFACE = 0.6
local under = Config.swimming.underSurface
local CATCH_HINT = "Catch hint"

local models = ReplicatedStorage:WaitForChild("SeaAnimalModels", MODELS_WAIT)
if models == nil then
	return
end

local random = Random.new()
local isPhone = DeviceSpeed.isPhone()
local player = Players.LocalPlayer

local folder = Instance.new("Folder")
folder.Name = "SeaLife"
folder.Parent = Workspace

local function nextNumber(): number
	return random:NextNumber()
end

-- Nil when the server couldn't join the model, because loose parts would be too slow to move.
local function makePart(kind: string, scale: number): BasePart?
	local template = models:FindFirstChild(kind)
	if template == nil or not template:IsA("BasePart") then
		return nil
	end
	local part = PlantCopy.make(template, AWAY, scale) :: BasePart
	part.Parent = folder
	return part
end

local schools: { School } = {}
for index = 1, if isPhone then Config.schools.phoneAmount else Config.schools.amount do
	local fish: { SchoolFish } = {}
	for _ = 1, if isPhone then Config.schools.phoneFishEach else Config.schools.fishEach do
		local part = makePart(SCHOOL_KINDS[index % #SCHOOL_KINDS + 1], random:NextNumber(0.8, 1.15))
		if part then
			table.insert(fish, {
				part = part,
				offset = random:NextUnitVector() * random:NextNumber(0.35, 1) * SCHOOL_SIZE,
				position = AWAY.Position,
				facing = Vector3.zAxis,
				lag = random:NextNumber(1.4, 2.6),
			})
		end
	end
	table.insert(schools, { fish = fish, swimmer = nil, isScared = false })
end

local animals: { Animal } = {}
for kind, rule in Config.seaAnimals do
	for _ = 1, if isPhone then rule.phoneAmount else rule.amount do
		local part = makePart(kind, random:NextNumber(0.85, 1.2))
		if part then
			table.insert(animals, { part = part, kind = kind, speed = rule.speed, swimmer = nil })
		end
	end
end

-- Fish near the camera that can be caught.
local swimmingSpots: { Caught } = {}

local parts: { BasePart } = {}
local places: { CFrame } = {}

local function move(part: BasePart, place: CFrame)
	table.insert(parts, part)
	table.insert(places, place * part.PivotOffset:Inverse())
end

local function steer(swimmer: SeaSwim.Swimmer, delta: number, speed: number, turnSpeed: number)
	if SeaSwim.hasArrived(swimmer) or not SeaSwim.step(swimmer, delta, speed, turnSpeed) then
		SeaSwim.turn(swimmer, nextNumber)
	end
end

local function moveSchool(
	school: School,
	now: number,
	delta: number,
	drop: number,
	character: Vector3?
)
	local swimmer = school.swimmer
	if swimmer == nil then
		return
	end
	local rule = Config.schools
	local middle = Vector3.new(swimmer.x, swimmer.y, swimmer.z)
	local distance = if character then (character - middle).Magnitude else math.huge
	if character and distance < rule.scaredAt and not school.isScared then
		school.isScared = true
		SeaSwim.turn(swimmer, nextNumber, character.X, character.Z)
	elseif distance > rule.scaredAt * 1.8 then
		-- Later than it started, or the school would shake at the edge.
		school.isScared = false
	end
	steer(
		swimmer,
		delta,
		if school.isScared then rule.scaredSpeed else rule.speed,
		Config.swimming.turnSpeed * (if school.isScared then SCARED_TURN else 1)
	)

	local place = CFrame.new(
		swimmer.x,
		LowSea.swimHeight(swimmer.x, swimmer.y, swimmer.z, drop, under),
		swimmer.z
	) * CFrame.Angles(0, swimmer.yaw, 0)
	for index, fish in school.fish do
		-- Every fish follows its own place in the school a bit late, so they don't move as one block.
		local time = now + index * 1.7
		local wander = Vector3.new(math.sin(time * 0.9), math.sin(time * 0.7) * 0.5, math.cos(time))
		local goal = place * (fish.offset + wander * 0.7)
		local haste = if school.isScared then 2.5 else 1
		local step = (goal - fish.position) * (1 - math.exp(-fish.lag * haste * delta))
		fish.position += step
		local ahead = place.LookVector * 0.4 + step / math.max(delta, 0.001) * 0.2
		fish.facing = fish.facing:Lerp(ahead, math.min(delta * 6, 1))
		local wiggle = math.sin(time * (if school.isScared then 26 else 13)) * 0.22
		if fish.facing.Magnitude > 0.01 then
			move(
				fish.part,
				CFrame.lookAlong(fish.position, fish.facing) * CFrame.Angles(0, wiggle, 0)
			)
		end
	end
end

local function moveAnimal(animal: Animal, now: number, delta: number, drop: number)
	local swimmer = animal.swimmer
	if swimmer == nil then
		return
	end
	steer(swimmer, delta, animal.speed, Config.swimming.turnSpeed * 0.4)
	local place = CFrame.new(
		swimmer.x,
		LowSea.swimHeight(swimmer.x, swimmer.y, swimmer.z, drop, under),
		swimmer.z
	) * CFrame.Angles(0, swimmer.yaw, 0)
	if animal.kind == "Seahorse" then
		-- Bobs up and down.
		place *= CFrame.new(0, math.sin(now * 1.4) * 0.4, 0)
	else
		-- Rolls and dips slowly, like gliding.
		place *= CFrame.Angles(math.sin(now * 0.9) * 0.1, 0, math.sin(now * 0.7) * 0.14)
	end
	move(animal.part, place)
end

-- Small circles, so the fish stay within reach of the place where they can be caught.
local function moveCaught(caught: Caught, now: number, drop: number)
	local lying = LowSea.lying(caught.middle, drop, caught.offset, now)
	if lying then
		move(caught.part, lying)
		return
	end
	local angle = now * Config.swimming.circleSpeed + caught.offset
	local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local position = caught.middle
		+ out * Config.swimming.circle
		+ Vector3.new(0, math.sin(now * 0.8 + caught.offset) * 0.2, 0)
	local y = LowSea.swimHeight(position.X, position.Y, position.Z, drop, UNDER_SURFACE)
	position = Vector3.new(position.X, y, position.Z)
	local facing = Vector3.new(-out.Z, 0, out.X)
	local wiggle = math.sin(now * 7 + caught.offset) * 0.14
	move(caught.part, CFrame.lookAlong(position, facing) * CFrame.Angles(0, wiggle, 0))
end

local function isFar(swimmer: SeaSwim.Swimmer?, camera: Vector3): boolean
	return swimmer == nil
		or Shape.distance(swimmer.x, swimmer.z, camera.X, camera.Z) > Config.swimming.tooFar
end

-- Moves animals that were left behind to a new place near the camera, or away when there is no sea.
local function placeAnimals(camera: Vector3)
	for _, school in schools do
		if isFar(school.swimmer, camera) then
			local swimmer = SeaSwim.new(nextNumber, camera.X, camera.Z, false)
			school.swimmer = swimmer
			school.isScared = false
			for _, fish in school.fish do
				if swimmer then
					fish.position = Vector3.new(swimmer.x, swimmer.y, swimmer.z) + fish.offset
				else
					fish.part.CFrame = AWAY
				end
			end
		end
	end
	for _, animal in animals do
		if isFar(animal.swimmer, camera) then
			local swimmer = SeaSwim.new(nextNumber, camera.X, camera.Z, animal.kind == "Stingray")
			animal.swimmer = swimmer
			if swimmer == nil then
				animal.part.CFrame = AWAY
			end
		end
	end
end

-- Marks the animals that can be caught with a small ring, because most fish in the sea are only for looks.
local function addHint(root: BasePart)
	local sign = Instance.new("BillboardGui")
	sign.Name = CATCH_HINT
	sign.Size = UDim2.fromOffset(14, 14)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 1.8, 0)
	sign.MaxDistance = Config.swimming.hintDistance
	-- The water would hide it otherwise.
	sign.AlwaysOnTop = true

	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.one / 2
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromOffset(8, 8)
	ring.BackgroundTransparency = 1
	ring.Parent = sign
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = ring
	local line = Instance.new("UIStroke")
	line.Color = Color3.fromRGB(255, 244, 200)
	line.Thickness = 2
	line.Transparency = 0.2
	line.Parent = ring
	sign.Parent = root
end

local function findCaught(camera: Vector3)
	local found: { Caught } = {}
	for _, root in CollectionService:GetTagged(Messages.spotTag) do
		if root:GetAttribute(Messages.spotKind) ~= "Fish" or not root:IsA("BasePart") then
			continue
		end
		local creature = SeaCreatures.kinds[root:GetAttribute(Messages.spotLook) :: string]
		local part = root:FindFirstChild("Plant")
		if
			creature == nil
			or part == nil
			or (root.Position - camera).Magnitude > Config.swimming.circleDistance
		then
			continue
		end
		if root:FindFirstChild(CATCH_HINT) == nil then
			addHint(root)
		end
		if creature.swims and part:IsA("BasePart") then
			table.insert(found, {
				part = part,
				middle = root.Position - Vector3.yAxis * root.Size.Y / 2,
				offset = (root:GetAttribute(Messages.spotId) :: number) * 1.3,
			})
		end
	end
	swimmingSpots = found
end

RunService.Heartbeat:Connect(function(delta)
	local now = os.clock()
	local step = math.min(delta, LONGEST_STEP)
	local drop = Weather.seaDrop()
	local character = player.Character
	local position = if character then character:GetPivot().Position else nil

	table.clear(parts)
	table.clear(places)
	for _, school in schools do
		moveSchool(school, now, step, drop, position)
	end
	for _, animal in animals do
		moveAnimal(animal, now, step, drop)
	end
	for _, caught in swimmingSpots do
		-- Someone may have just caught it.
		if caught.part.Parent then
			moveCaught(caught, now, drop)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

while true do
	local camera = Workspace.CurrentCamera
	if camera then
		placeAnimals(camera.CFrame.Position)
		findCaught(camera.CFrame.Position)
	end
	task.wait(LOOK_SECONDS)
end
