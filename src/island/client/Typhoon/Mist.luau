--!strict
-- What blows past in a thunderstorm: soft sheets of rain, and mist that drifts low between the trees.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local Outside = require(script.Parent:WaitForChild("Outside"))
local PictureRain = require(script.Parent:WaitForChild("PictureRain"))
local Pictures = require(script.Parent:WaitForChild("Pictures"))
local Weather = require(script.Parent:WaitForChild("Weather"))

local Mist = {}

local look = Config.look
local SOFT_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local MIST_COLOR = Color3.fromRGB(150, 154, 186)
local SHEET_COLOR = Color3.fromRGB(170, 178, 214)
-- The sheets start this far in front of the camera and this far above it.
local AHEAD, ABOVE = 34, 32
local SHEET_SPEED = 85
local SHEET_AREA = Vector3.new(70, 1, 40)
-- Share of the wind that mist moves with.
local MIST_WIND = 0.16
local ROOF_SEARCH = 60
local MIST_HEIGHT = 2.5

local random = Random.new()

local function makeEmitter(folder: Folder, name: string, size: Vector3): ParticleEmitter
	local place = Instance.new("Part")
	place.Name = name
	place.Anchored = true
	place.CanCollide = false
	place.CanQuery = false
	place.CanTouch = false
	place.Transparency = 1
	place.Size = size
	place.Parent = folder
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SOFT_TEXTURE
	emitter.LightInfluence = 1
	emitter.Rate = 0
	emitter.Parent = place
	return emitter
end

local function blowMist(emitter: ParticleEmitter, camera: CFrame, wind: Vector3)
	local turn = random:NextNumber(0, 2 * math.pi)
	local distance = random:NextNumber(look.mistDistance[1], look.mistDistance[2])
	local from = camera.Position
		+ Vector3.new(math.sin(turn) * distance, ROOF_SEARCH, math.cos(turn) * distance)
	-- Water counts too, so mist also drifts over a flood.
	local hit = Workspace:Raycast(from, Vector3.yAxis * -3 * ROOF_SEARCH)
	-- On anything but the ground it would come out of a roof.
	if hit == nil or hit.Instance ~= Workspace.Terrain then
		return
	end
	local speed = wind.Magnitude * MIST_WIND
	emitter.Speed = NumberRange.new(speed * 0.7, speed * 1.2)
	local spot = hit.Position + Vector3.yAxis * MIST_HEIGHT
	local place = emitter.Parent :: BasePart
	place.CFrame = if wind.Magnitude > 0.1 then CFrame.lookAlong(spot, wind) else CFrame.new(spot)
	-- The picture is an animation of 8 by 8 frames. Our own is one soft spot.
	local picture = Pictures.get("mist")
	emitter.Texture = picture or SOFT_TEXTURE
	emitter.FlipbookLayout = if picture
		then Enum.ParticleFlipbookLayout.Grid8x8
		else Enum.ParticleFlipbookLayout.None
	emitter:Emit(1)
end

function Mist.start()
	local isPhone = DeviceSpeed.isPhone()
	local mistSeconds = if isPhone then look.phoneMistSeconds else look.mistSeconds
	local sheetRate = if isPhone then look.phoneSheets else look.sheets
	local folder = Instance.new("Folder")
	folder.Name = "StormMist"

	local mist = makeEmitter(folder, "Mist", Vector3.new(8, 1, 1))
	mist.Color = ColorSequence.new(MIST_COLOR)
	mist.Size = NumberSequence.new(9, 22)
	mist.Squash = NumberSequence.new(-0.6)
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.72),
		NumberSequenceKeypoint.new(0.7, 0.78),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.Lifetime = NumberRange.new(5, 8)
	mist.EmissionDirection = Enum.NormalId.Front
	mist.SpreadAngle = Vector2.new(8, 3)
	mist.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	mist.Rotation = NumberRange.new(-8, 8)

	local sheets = makeEmitter(folder, "RainSheets", SHEET_AREA)
	sheets.Color = ColorSequence.new(SHEET_COLOR)
	sheets.Size = NumberSequence.new(16)
	-- Tall and narrow, and turned the way they fall.
	sheets.Squash = NumberSequence.new(1.6)
	sheets.Orientation = Enum.ParticleOrientation.VelocityParallel
	sheets.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.86),
		NumberSequenceKeypoint.new(0.7, 0.88),
		NumberSequenceKeypoint.new(1, 1),
	})
	sheets.Lifetime = NumberRange.new(0.5, 0.7)
	sheets.Speed = NumberRange.new(SHEET_SPEED)
	sheets.EmissionDirection = Enum.NormalId.Bottom
	folder.Parent = Workspace

	local sinceMist = 0
	RunService.Heartbeat:Connect(function(delta)
		local camera = Workspace.CurrentCamera
		local thunder = if Weather.state() == "Typhoon" then Weather.thunder() else 0
		if camera == nil or thunder <= 0 or Graphics.isLow() then
			sheets.Rate = 0
			return
		end
		local wind = Workspace.GlobalWind
		-- Indoors neither may show, because they go through walls.
		local isOutside = Outside.isCamera()
		sheets.Rate = if isOutside and not PictureRain.isShown()
			then sheetRate * thunder * Weather.bySignal(look.rainDrops)
			else 0
		local ahead = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		local velocity = Vector3.new(0, -look.dropSpeed, 0) + wind * look.thunderSlant
		local falling = velocity.Unit
		local middle = camera.CFrame.Position + ahead * AHEAD
		local place = sheets.Parent :: BasePart
		-- Its bottom faces the way the rain falls.
		place.CFrame = CFrame.lookAlong(middle - falling * ABOVE, falling)
			* CFrame.Angles(math.rad(90), 0, 0)
		sinceMist += delta * thunder
		if sinceMist > mistSeconds then
			sinceMist = 0
			if isOutside then
				blowMist(mist, camera.CFrame, wind)
			end
		end
	end)
end

return Mist
