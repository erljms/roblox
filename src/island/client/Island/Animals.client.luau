--!strict
-- Butterflies near the ground, birds that circle in the sky, and leaves that fall in the pine forest. They
-- exist only on this player's screen, follow the camera around, and are all moved by one loop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Scenery"))
local IslandConfig = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Rules = Shared:WaitForChild("Island")
local Shape = require(Rules:WaitForChild("Shape"))
local Surface = require(Rules:WaitForChild("Surface"))
local Weather = require(script.Parent.Parent:WaitForChild("Typhoon"):WaitForChild("Weather"))

type Butterfly = { left: BasePart, right: BasePart, home: Vector3?, offset: number }
type Bird = { body: BasePart, left: BasePart, right: BasePart, offset: number, side: number }
type Flock = { birds: { Bird }, middle: Vector3?, turn: number }
type Leaf = { part: BasePart, start: Vector3?, bornAt: number, offset: number }

local WING_COLORS = {
	Color3.fromRGB(244, 176, 60),
	Color3.fromRGB(250, 246, 232),
	Color3.fromRGB(110, 170, 236),
	Color3.fromRGB(240, 130, 90),
}
local LEAF_COLORS = {
	Color3.fromRGB(150, 160, 70),
	Color3.fromRGB(190, 140, 60),
	Color3.fromRGB(90, 130, 70),
}
-- Parts can't be hidden cheaply, so unused ones wait far below the island.
local AWAY = CFrame.new(0, -400, 0)
local HOME_TRIES = 6
-- Before a storm the birds fly off to the horizon. That takes this long, both ways.
local LEAVE_SECONDS = 20
local LEAVE_DISTANCE = 900
local LEAVE_HEIGHT = 120

local random = Random.new()
local isPhone = DeviceSpeed.isPhone()

local folder = Instance.new("Folder")
folder.Name = "Animals"
folder.Parent = Workspace

local function makePart(size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Size = size
	part.Color = color
	part.CFrame = AWAY
	part.Parent = folder
	return part
end

local butterflies: { Butterfly } = {}
for index = 1, if isPhone then Config.butterflies.phoneAmount else Config.butterflies.amount do
	local color = WING_COLORS[index % #WING_COLORS + 1]
	local size = Vector3.new(0.5, 0.05, 0.6)
	table.insert(butterflies, {
		left = makePart(size, color),
		right = makePart(size, color),
		home = nil,
		offset = index * 17,
	})
end

local flocks: { Flock } = {}
for flockIndex = 1, if isPhone then Config.birds.phoneFlocks else Config.birds.flocks do
	local birds: { Bird } = {}
	for index = 1, Config.birds.perFlock do
		local gray = Color3.fromRGB(70, 74, 84)
		-- A V shape: the first bird leads, and the others follow on both sides.
		local row = index // 2
		table.insert(birds, {
			body = makePart(Vector3.new(0.6, 0.5, 2.2), gray),
			left = makePart(Vector3.new(2.4, 0.12, 0.9), gray),
			right = makePart(Vector3.new(2.4, 0.12, 0.9), gray),
			offset = row * 5,
			side = if index % 2 == 0 then row * 4 else -row * 4,
		})
	end
	-- Every second flock circles the other way.
	table.insert(
		flocks,
		{ birds = birds, middle = nil, turn = if flockIndex % 2 == 0 then -1 else 1 }
	)
end

local leaves: { Leaf } = {}
for index = 1, if isPhone then Config.leaves.phoneAmount else Config.leaves.amount do
	table.insert(leaves, {
		part = makePart(Vector3.new(0.35, 0.04, 0.5), LEAF_COLORS[index % #LEAF_COLORS + 1]),
		start = nil,
		bornAt = 0,
		offset = index * 5,
	})
end

local function pointAround(center: Vector3, nearest: number, farthest: number): (number, number)
	local angle = random:NextNumber(0, 2 * math.pi)
	local distance = random:NextNumber(nearest, farthest)
	return center.X + math.cos(angle) * distance, center.Z + math.sin(angle) * distance
end

-- A grassy place near the camera, or nil if there is none close by.
local function findMeadow(camera: Vector3): Vector3?
	for _ = 1, HOME_TRIES do
		local x, z = pointAround(camera, Config.butterflies.nearest, Config.butterflies.farthest)
		local height = Shape.heightAt(x, z)
		local material = Surface.materialAt(x, z, height, Shape.slopeAt(x, z))
		if
			(material == "Grass" or material == "LeafyGrass")
			and height > Shape.waterLevelAt(x, z, height)
			and math.abs(height - camera.Y) < Config.butterflies.tooFar
		then
			return Vector3.new(x, height, z)
		end
	end
	return nil
end

local parts: { BasePart } = {}
local places: { CFrame } = {}

local function move(part: BasePart, place: CFrame)
	table.insert(parts, part)
	table.insert(places, place)
end

-- Two wings that turn around the body between them. `flap` is an angle.
local function moveWings(left: BasePart, right: BasePart, body: CFrame, flap: number)
	local half = left.Size.X / 2
	move(left, body * CFrame.Angles(0, 0, -flap) * CFrame.new(-half, 0, 0))
	move(right, body * CFrame.Angles(0, 0, flap) * CFrame.new(half, 0, 0))
end

local function butterflyPosition(home: Vector3, time: number): Vector3
	return home
		+ Vector3.new(
			math.sin(time * 0.7) * 5 + math.sin(time * 1.9) * 1.5,
			2.6 + math.sin(time * 1.3) * 1.2 + math.sin(time * 5) * 0.25,
			math.cos(time * 0.55) * 5 + math.cos(time * 2.3) * 1.5
		)
end

local function moveButterfly(butterfly: Butterfly, now: number)
	local home = butterfly.home
	if home == nil then
		move(butterfly.left, AWAY)
		move(butterfly.right, AWAY)
		return
	end
	local time = now + butterfly.offset
	local position = butterflyPosition(home, time)
	local ahead = butterflyPosition(home, time + 0.1)
	local body = CFrame.lookAt(position, ahead)
	moveWings(butterfly.left, butterfly.right, body, 0.3 + 0.9 * math.abs(math.sin(time * 9)))
end

-- 0 while the birds are here, 1 when they are gone.
local gone = 0

local function isBadWeather(): boolean
	local state = Weather.state()
	return state ~= "Calm" and state ~= "Drought" and state ~= "DroughtWarning"
end

local function moveFlock(flock: Flock, now: number)
	local middle = flock.middle
	if middle == nil then
		return
	end
	local radius = Config.birds.circleRadius
	for index, bird in flock.birds do
		local angle = flock.turn * (now * Config.birds.speed - bird.offset) / radius
		local reach = radius + bird.side
		local position = middle
			+ Vector3.new(LEAVE_DISTANCE, LEAVE_HEIGHT, LEAVE_DISTANCE * flock.turn) * gone * gone
			+ Vector3.new(
				math.cos(angle) * reach,
				math.sin(now * 0.4 + index) * 1.5,
				math.sin(angle) * reach
			)
		if gone >= 1 then
			move(bird.body, AWAY)
			move(bird.left, AWAY)
			move(bird.right, AWAY)
			continue
		end
		local forward = Vector3.new(-math.sin(angle), 0, math.cos(angle)) * flock.turn
		-- Leans into the circle.
		local body = CFrame.lookAlong(position, forward)
			* CFrame.Angles(0, 0, math.rad(12) * -flock.turn)
		move(bird.body, body)
		-- They flap for a while and then glide.
		local time = now + index * 0.35
		local effort = math.clamp(math.sin(time * 0.6) * 2 + 0.6, 0, 1)
		moveWings(bird.left, bird.right, body, 0.12 + math.sin(time * 8) * 0.55 * effort)
	end
end

local function isInForest(position: Vector3): boolean
	local forest = IslandConfig.pineForest
	return Shape.distance(position.X, position.Z, forest.x, forest.z) < forest.radius
end

local function moveLeaf(leaf: Leaf, now: number, camera: Vector3, inForest: boolean)
	local start = leaf.start
	local life = Config.leaves.height / Config.leaves.fallSpeed
	local age = now - leaf.bornAt
	if start == nil or age > life then
		if not inForest then
			leaf.start = nil
			move(leaf.part, AWAY)
			return
		end
		local x, z = pointAround(camera, 4, Config.leaves.distance)
		local newStart = Vector3.new(x, Shape.heightAt(x, z) + Config.leaves.height, z)
		-- The first ones start partway down, so they don't all fall together.
		age = if start == nil then random:NextNumber(0, life) else 0
		leaf.start, leaf.bornAt = newStart, now - age
		start = newStart
	end
	local time = age + leaf.offset
	local drift = Workspace.GlobalWind * age * 0.15
	local place = CFrame.new(
		(start :: Vector3)
			+ Vector3.new(
				math.sin(time * 1.4) * 1.5 + drift.X,
				-age * Config.leaves.fallSpeed,
				math.cos(time * 1.1) * 1.5 + drift.Z
			)
	) * CFrame.Angles(math.sin(time * 2) * 0.8, time, math.cos(time * 1.7) * 0.8)
	move(leaf.part, place)
end

local function moveFlockMiddles(camera: Vector3)
	for _, flock in flocks do
		local middle = flock.middle
		local tooFar = Config.birds.circleRadius + Config.birds.distance * 2
		if
			middle == nil
			or Vector3.new(middle.X - camera.X, 0, middle.Z - camera.Z).Magnitude > tooFar
		then
			local x, z = pointAround(camera, 0, Config.birds.distance)
			local ground = math.max(Shape.heightAt(x, z), IslandConfig.seaLevel, camera.Y - 20)
			flock.middle = Vector3.new(x, ground + Config.birds.height, z)
		end
	end
end

local function moveHomes(camera: Vector3)
	for _, butterfly in butterflies do
		local home = butterfly.home
		if gone > 0 then
			butterfly.home = nil
		elseif home == nil or (home - camera).Magnitude > Config.butterflies.tooFar then
			butterfly.home = findMeadow(camera)
		end
	end
end

RunService.Heartbeat:Connect(function(delta)
	local step = delta / LEAVE_SECONDS
	gone = math.clamp(gone + (if isBadWeather() then step else -step), 0, 1)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local now = os.clock()
	local position = camera.CFrame.Position
	local inForest = isInForest(position)

	table.clear(parts)
	table.clear(places)
	for _, butterfly in butterflies do
		moveButterfly(butterfly, now)
	end
	for _, flock in flocks do
		moveFlock(flock, now)
	end
	for _, leaf in leaves do
		moveLeaf(leaf, now, position, inForest)
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end)

while true do
	local camera = Workspace.CurrentCamera
	if camera then
		moveHomes(camera.CFrame.Position)
		moveFlockMiddles(camera.CFrame.Position)
	end
	task.wait(1)
end
