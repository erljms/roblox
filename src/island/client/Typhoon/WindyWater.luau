--!strict
-- White foam and spray that strong wind blows over the sea, the river and a flood, near the camera. Only for looks:
-- it doesn't change how high the water is or where it carries anyone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local GraphicsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Graphics"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local TreeSway = require(Shared:WaitForChild("Island"):WaitForChild("TreeSway"))

type Foam = {
	part: BasePart,
	mesh: SpecialMesh,
	from: Vector3,
	velocity: Vector3,
	size: Vector3,
	-- How long it lasts, and how long it is there already. Not on the water while `seconds` is 0.
	seconds: number,
	passed: number,
}

local WindyWater = {}

local rule = Config.look.windyWater
local COLOR = Color3.fromRGB(232, 238, 246)
local SPRAY_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local AWAY = CFrame.new(0, -500, 0)
local SEARCH_UP, SEARCH_DOWN = 40, 160
-- Waves are at most about 1 stud high.
local WAVE_SHARE = 0.4
-- Water that is this much higher or lower at the end of the way is other water, like a waterfall.
local SAME_WATER = 0.5

local random = Random.new()
local foams: { Foam } = {}
local spray: ParticleEmitter
local sprayPlace: BasePart

local function make(folder: Folder): Foam
	local part = Instance.new("Part")
	part.Name = "WindFoam"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = COLOR
	part.Transparency = 0.35
	part.Size = Vector3.one
	part.CFrame = AWAY
	-- Long, flat and round, so it has no corners.
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	part.Parent = folder
	return {
		part = part,
		mesh = mesh,
		from = Vector3.zero,
		velocity = Vector3.zero,
		size = Vector3.one,
		seconds = 0,
		passed = 0,
	}
end

local function makeSpray(folder: Folder)
	sprayPlace = Instance.new("Part")
	sprayPlace.Name = "WindSpray"
	sprayPlace.Anchored = true
	sprayPlace.CanCollide = false
	sprayPlace.CanQuery = false
	sprayPlace.CanTouch = false
	sprayPlace.Transparency = 1
	sprayPlace.Size = Vector3.one * 0.5
	spray = Instance.new("ParticleEmitter")
	spray.Texture = SPRAY_TEXTURE
	spray.Color = ColorSequence.new(COLOR)
	spray.Size = NumberSequence.new(0.8, 4)
	spray.Transparency = NumberSequence.new(0.6, 1)
	spray.Lifetime = NumberRange.new(0.6, 1.1)
	spray.EmissionDirection = Enum.NormalId.Front
	spray.SpreadAngle = Vector2.new(12, 10)
	spray.LightInfluence = 1
	spray.Rate = 0
	spray.Parent = sprayPlace
	sprayPlace.Parent = folder
end

-- The top of the water at a place, or nil when there is ground, a roof or a boat.
local function waterAt(x: number, y: number, z: number): Vector3?
	local from = Vector3.new(x, y + SEARCH_UP, z)
	local hit = Workspace:Raycast(from, Vector3.yAxis * -(SEARCH_UP + SEARCH_DOWN))
	return if hit and hit.Material == Enum.Material.Water then hit.Position else nil
end

local function startFoam(foam: Foam, camera: CFrame, wind: Vector3): boolean
	-- More of them near the camera than far away, and most in front of it.
	local ahead = camera.LookVector * Vector3.new(1, 0, 1) * rule.reach * 0.4
	local turn = random:NextNumber(0, 2 * math.pi)
	local distance = random:NextNumber(4, rule.reach)
	local x = camera.Position.X + ahead.X + math.sin(turn) * distance
	local z = camera.Position.Z + ahead.Z + math.cos(turn) * distance
	local seconds = random:NextNumber(rule.seconds[1], rule.seconds[2])
	local velocity = wind * rule.windShare * random:NextNumber(0.7, 1.2)
	local first = waterAt(x, camera.Position.Y, z)
	if first == nil then
		return false
	end
	local last = waterAt(x + velocity.X * seconds, camera.Position.Y, z + velocity.Z * seconds)
	if last == nil or math.abs(last.Y - first.Y) > SAME_WATER then
		return false
	end
	foam.from = first
	foam.velocity = velocity
	foam.seconds = seconds
	foam.passed = 0
	foam.size = Vector3.new(random:NextNumber(0.25, 0.6), 0.14, random:NextNumber(1.6, 5))
	return true
end

local function throwSpray(foam: Foam, wind: Vector3)
	local speed = wind.Magnitude * rule.sprayWind
	spray.Speed = NumberRange.new(speed * 0.7, speed * 1.2)
	sprayPlace.CFrame = CFrame.lookAlong(foam.from + Vector3.yAxis * 0.4, wind + Vector3.yAxis * 8)
	spray:Emit(rule.sprayBits)
end

local function update(camera: CFrame, wind: Vector3, amount: number, delta: number)
	local waves = Workspace.Terrain.WaterWaveSize * WAVE_SHARE
	local parts: { BasePart } = {}
	local places: { CFrame } = {}
	local tries = 0
	for index, foam in foams do
		foam.passed += delta
		if foam.passed >= foam.seconds then
			foam.seconds = 0
			-- Only a few each frame, because each one has to look for water.
			if index <= amount and tries < rule.triesPerFrame then
				tries += 1
				if startFoam(foam, camera, wind) and tries == 1 and not Graphics.isLow() then
					throwSpray(foam, wind)
				end
			end
		end
		local place = AWAY
		if foam.seconds > 0 then
			-- Opens and closes once, instead of popping in and out.
			local open = math.sin(math.clamp(foam.passed / foam.seconds, 0, 1) * math.pi)
			local spot = foam.from + foam.velocity * foam.passed + Vector3.yAxis * waves
			place = CFrame.lookAlong(spot, foam.velocity)
			foam.mesh.Scale =
				Vector3.new(foam.size.X * open, foam.size.Y, foam.size.Z * (0.4 + 0.6 * open))
		end
		parts[index] = foam.part
		places[index] = place
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

function WindyWater.start()
	local folder = Instance.new("Folder")
	folder.Name = "WindyWater"
	for _ = 1, if DeviceSpeed.isPhone() then rule.phoneMost else rule.most do
		table.insert(foams, make(folder))
	end
	makeSpray(folder)
	folder.Parent = Workspace

	local wasWindy = false
	RunService.Heartbeat:Connect(function(delta)
		local camera = Workspace.CurrentCamera
		local wind = Workspace.GlobalWind
		local force = TreeSway.force(wind.Magnitude)
		local isWindy = camera ~= nil and force > rule.startForce
		if camera == nil or not (isWindy or wasWindy) then
			return
		end
		local amount = #foams * force * Graphics.share(GraphicsConfig.low.foam)
		update(camera.CFrame, wind, if isWindy then math.ceil(amount) else 0, delta)
		-- Goes on until the last foam is gone.
		wasWindy = isWindy
		for _, foam in foams do
			wasWindy = wasWindy or foam.seconds > 0
		end
	end)
end

return WindyWater
