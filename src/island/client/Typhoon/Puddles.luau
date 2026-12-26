--!strict
-- Puddles that form on flat ground near the camera during a thunderstorm and after a flood. They mirror a bit of the
-- sky, and shrink while the soil dries. They are only for looks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Cave = require(Shared:WaitForChild("Island"):WaitForChild("Cave"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local NumberStream = require(Shared:WaitForChild("Island"):WaitForChild("NumberStream"))
local Weather = require(script.Parent:WaitForChild("Weather"))

type Puddle = { part: BasePart, mesh: SpecialMesh, isUsed: boolean }

local Puddles = {}

local rule = Config.look.puddles
local COLOR = Color3.fromRGB(74, 84, 112)
local AWAY = CFrame.new(0, -500, 0)
local THICK = 0.22
local SEARCH_UP, SEARCH_DOWN = 60, 160

local folder = Instance.new("Folder")
folder.Name = "Puddles"
local puddles: { [string]: Puddle } = {}
local spare: { Puddle } = {}

local function make(): Puddle
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = COLOR
	part.Reflectance = 0.35
	part.Transparency = 0.25
	part.Size = Vector3.one
	part.CFrame = AWAY
	-- A flat round shape that is longer than it is wide, with edges that go into the ground.
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	part.Parent = folder
	return { part = part, mesh = mesh, isUsed = false }
end

-- The ground under a place, or nil when there is water, a house or a tree there.
local function groundAt(x: number, y: number, z: number): RaycastResult?
	local from = Vector3.new(x, y + SEARCH_UP, z)
	local hit = Workspace:Raycast(from, Vector3.yAxis * -(SEARCH_UP + SEARCH_DOWN))
	if hit and hit.Instance == Workspace.Terrain and hit.Material ~= Enum.Material.Water then
		return hit
	end
	return nil
end

-- Where a puddle lies in this square, and how long and wide it is. The same every time.
local function find(cellX: number, cellZ: number, y: number): (CFrame?, Vector3?)
	local next = NumberStream.new((cellX * 7919 + cellZ * 104729) % 1000003)
	-- The first numbers of seeds that are close together look alike.
	for _ = 1, 3 do
		next()
	end
	if next() > rule.chance then
		return nil, nil
	end
	local x = (cellX + 0.2 + 0.6 * next()) * rule.square
	local z = (cellZ + 0.2 + 0.6 * next()) * rule.square
	local length = rule.size[1] + (rule.size[2] - rule.size[1]) * next()
	local width = length * (0.5 + 0.3 * next())
	local turn = next() * math.pi
	local middle = groundAt(x, y, z)
	if middle == nil then
		return nil, nil
	end
	local lowest, highest = middle.Position.Y, middle.Position.Y
	for index = 0, 3 do
		local angle = turn + index * math.pi / 2
		local out = (if index % 2 == 0 then length else width) / 2
		local edge = groundAt(x + math.cos(angle) * out, y, z - math.sin(angle) * out)
		if edge == nil then
			return nil, nil
		end
		lowest = math.min(lowest, edge.Position.Y)
		highest = math.max(highest, edge.Position.Y)
	end
	if highest - lowest > rule.unevenness then
		return nil, nil
	end
	local place = CFrame.new(x, middle.Position.Y, z) * CFrame.Angles(0, turn, 0)
	return place, Vector3.new(length, THICK, width)
end

local function update(position: Vector3, wet: number, most: number, reach: number)
	for _, puddle in puddles do
		puddle.isUsed = false
	end
	local used = 0
	local middleX = math.floor(position.X / rule.square)
	local middleZ = math.floor(position.Z / rule.square)
	local cells = math.ceil(reach / rule.square)
	if wet > 0 and not Cave.contains(position.X, position.Y, position.Z) then
		-- From the middle out, so the nearest squares get theirs first.
		for ring = 0, cells do
			for x = middleX - ring, middleX + ring do
				for z = middleZ - ring, middleZ + ring do
					local isEdge = math.max(math.abs(x - middleX), math.abs(z - middleZ)) == ring
					if not isEdge or used >= most then
						continue
					end
					local place, size = find(x, z, position.Y)
					if place == nil or size == nil then
						continue
					end
					local key = `{x}:{z}`
					local puddle = puddles[key] or table.remove(spare) or make()
					puddles[key] = puddle
					puddle.isUsed = true
					used += 1
					puddle.part.CFrame = place
					-- Grows from its middle.
					puddle.mesh.Scale = Vector3.new(size.X * wet, size.Y, size.Z * wet)
				end
			end
		end
	end
	for key, puddle in puddles do
		if not puddle.isUsed then
			puddle.part.CFrame = AWAY
			puddles[key] = nil
			table.insert(spare, puddle)
		end
	end
end

function Puddles.start()
	folder.Parent = Workspace
	local isPhone = DeviceSpeed.isPhone()
	local most = if isPhone then rule.phoneMost else rule.most
	local reach = if isPhone then rule.phoneReach else rule.reach
	task.spawn(function()
		-- How far they are filled.
		local full = 0
		while true do
			local passed = task.wait(rule.checkSeconds)
			local state = Weather.state()
			if (state == "Typhoon" and Weather.thunder() > 0.5) or state == "Receding" then
				full = math.min(full + passed / rule.fillSeconds, 1)
			elseif Weather.wetness() == 0 then
				full = 0
			end
			local wet = if Graphics.isLow() then 0 else full * Weather.wetness()
			local camera = Workspace.CurrentCamera
			if camera and (wet > 0 or next(puddles) ~= nil) then
				update(camera.CFrame.Position, wet, most, reach)
			end
		end
	end)
end

return Puddles
