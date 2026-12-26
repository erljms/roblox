--!strict
-- Where raindrops land: small rings that open on the ground and the water, and a few bits that jump up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Pictures = require(script.Parent:WaitForChild("Pictures"))

type Ring = { shape: CylinderHandleAdornment, startedAt: number, size: number, isShown: boolean }

local Splashes = {}

local look = Config.look
local COLOR = Color3.fromRGB(196, 206, 218)
local GROUND_SIZE, WATER_SIZE = 0.45, 1.1
-- Steeper than this gets no ring.
local FLATTEST = 0.8
-- Waves are at most about 1 stud high.
local WAVE_SHARE = 0.4

local BITS_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local BITS_SIZE = NumberSequence.new(0.22, 0.1)
local SPREAD = Vector2.new(50, 50)
local PICTURE_SIZE = NumberSequence.new(0.6, 1.3)

local rings: { Ring } = {}
local nextRing = 1
local bits: ParticleEmitter
local bitsPlace: BasePart
local lastBits = 0

local function makeBits(folder: Folder)
	bitsPlace = Instance.new("Part")
	bitsPlace.Name = "SplashBits"
	bitsPlace.Anchored = true
	bitsPlace.CanCollide = false
	bitsPlace.CanQuery = false
	bitsPlace.CanTouch = false
	bitsPlace.Transparency = 1
	bitsPlace.Size = Vector3.one * 0.1
	bits = Instance.new("ParticleEmitter")
	bits.Texture = BITS_TEXTURE
	bits.Color = ColorSequence.new(COLOR)
	bits.Size = BITS_SIZE
	bits.Transparency = NumberSequence.new(0.2, 0.8)
	bits.Lifetime = NumberRange.new(0.15, 0.3)
	bits.Speed = NumberRange.new(4, 7)
	bits.Acceleration = Vector3.new(0, -45, 0)
	bits.SpreadAngle = SPREAD
	bits.EmissionDirection = Enum.NormalId.Top
	bits.LightInfluence = 1
	bits.Rate = 0
	bits.Parent = bitsPlace
	bitsPlace.Parent = folder
end

-- The picture is a ripple that lies flat where the drop landed. Our own bits jump up.
local function useTexture(picture: string?)
	local texture = picture or BITS_TEXTURE
	if bits.Texture ~= texture then
		bits.Texture = texture
		bits.Size = if picture then PICTURE_SIZE else BITS_SIZE
		-- Flat means across the way it moves, so it needs a little speed upward.
		bits.Orientation = if picture
			then Enum.ParticleOrientation.VelocityPerpendicular
			else Enum.ParticleOrientation.FacingCamera
		bits.SpreadAngle = if picture then Vector2.zero else SPREAD
		bits.Speed = if picture then NumberRange.new(0.05) else NumberRange.new(4, 7)
		bits.Acceleration = Vector3.new(0, if picture then 0 else -45, 0)
	end
end

function Splashes.land(hit: RaycastResult)
	if hit.Normal.Y < FLATTEST then
		return
	end
	local now = os.clock()
	local picture = Pictures.get("splash")
	useTexture(picture)
	if picture then
		if now ~= lastBits then
			lastBits = now
			bitsPlace.CFrame = CFrame.new(hit.Position + hit.Normal * 0.15)
			bits:Emit(1)
		end
		return
	end
	local ring = rings[nextRing]
	if ring.isShown then
		-- All of them are in use.
		return
	end
	nextRing = nextRing % #rings + 1
	local isWater = hit.Material == Enum.Material.Water
	local up = if isWater then Workspace.Terrain.WaterWaveSize * WAVE_SHARE + 0.05 else 0.12
	local spot = hit.Position + hit.Normal * up
	ring.size = if isWater then WATER_SIZE else GROUND_SIZE
	ring.startedAt = now
	ring.isShown = true
	-- The round side of the shape faces its Z axis, so this lays it on the ground.
	ring.shape.CFrame = CFrame.lookAlong(spot, hit.Normal, Vector3.xAxis)
	-- An emitter can only be in one place each frame.
	if now ~= lastBits and not isWater then
		lastBits = now
		bitsPlace.CFrame = CFrame.new(spot)
		bits:Emit(2)
	end
end

local function update()
	local now = os.clock()
	for _, ring in rings do
		if ring.isShown then
			local share = (now - ring.startedAt) / look.ringSeconds
			if share >= 1 then
				ring.isShown = false
				ring.shape.Visible = false
				continue
			end
			local radius = ring.size * (0.2 + 0.8 * math.sqrt(share))
			ring.shape.Radius = radius
			ring.shape.InnerRadius = radius * 0.86
			ring.shape.Transparency = 0.45 + 0.55 * share
			ring.shape.Visible = true
		end
	end
end

function Splashes.start()
	local folder = Instance.new("Folder")
	folder.Name = "RainSplashes"
	for _ = 1, if DeviceSpeed.isPhone() then look.phoneRings else look.rings do
		local shape = Instance.new("CylinderHandleAdornment")
		-- Its place counts from the terrain, which is in the middle of the world.
		shape.Adornee = Workspace.Terrain
		shape.AlwaysOnTop = false
		shape.Color3 = COLOR
		shape.Height = 0.02
		shape.Visible = false
		shape.Parent = folder
		table.insert(rings, { shape = shape, startedAt = 0, size = 0, isShown = false })
	end
	makeBits(folder)
	folder.Parent = Workspace
	RunService.PreRender:Connect(update)
end

return Splashes
