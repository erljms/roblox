--!strict
-- The rain made of pictures, for comparing it with our own drops, and raindrops that run over the screen in a
-- thunderstorm. Both only show under the open sky. Everywhere else our own drops fall, because those stop at roofs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local GraphicsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Graphics"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local Outside = require(script.Parent:WaitForChild("Outside"))
local Pictures = require(script.Parent:WaitForChild("Pictures"))
local Weather = require(script.Parent:WaitForChild("Weather"))

type Look = { name: string, size: number, rate: number, transparency: number }

local PictureRain = {}

local look = Config.look
-- One picture of light rain is a single drop, and one of heavy rain has many.
local LIGHT: Look = { name = "lightRain", size = 2.5, rate = 160, transparency = 0.35 }
local HEAVY: Look = { name = "heavyRain", size = 13, rate = 110, transparency = 0.35 }
local PHONE_SHARE = 0.35
local AREA = Vector3.new(80, 1, 80)
local ABOVE, AHEAD = 30, 14
local SPEED = 85
-- So faint that players see everything behind it.
local GLASS_TRANSPARENCY = 0.82
local GLASS_SECONDS = 2

local isShown = false

-- True while pictures take the place of our own drops.
function PictureRain.isShown(): boolean
	return isShown
end

local function makeRain(): (Part, ParticleEmitter)
	local place = Instance.new("Part")
	place.Name = "PictureRain"
	place.Anchored = true
	place.CanCollide = false
	place.CanQuery = false
	place.CanTouch = false
	place.Transparency = 1
	place.Size = AREA
	local emitter = Instance.new("ParticleEmitter")
	emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Speed = NumberRange.new(SPEED)
	emitter.Lifetime = NumberRange.new(0.6, 0.8)
	emitter.LightInfluence = 1
	emitter.Rate = 0
	emitter.Parent = place
	place.Parent = Workspace
	return place, emitter
end

local function makeGlass(): ImageLabel
	local gui = Instance.new("ScreenGui")
	gui.Name = "RainOnGlass"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	-- Behind every button.
	gui.DisplayOrder = -90
	local label = Instance.new("ImageLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.ScaleType = Enum.ScaleType.Crop
	label.ImageTransparency = 1
	label.Active = false
	label.Visible = false
	label.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return label
end

function PictureRain.start()
	local place, emitter = makeRain()
	local glass = makeGlass()
	local share = if DeviceSpeed.isPhone() then PHONE_SHARE else 1
	local glassShare = 0
	RunService.Heartbeat:Connect(function(delta)
		local camera = Workspace.CurrentCamera
		local isRaining = Pictures.isOn()
			and camera ~= nil
			and Weather.state() == "Typhoon"
			and Outside.isCamera()
		local thunder = Weather.thunder()
		local kind = if thunder > 0.5 then HEAVY else LIGHT
		local texture = if isRaining then Pictures.get(kind.name) else nil
		isShown = texture ~= nil
		emitter.Rate = if texture
			then kind.rate * share * Graphics.share(GraphicsConfig.low.rain)
			else 0
		if texture and camera then
			if emitter.Texture ~= texture then
				emitter.Texture = texture
				emitter.Size = NumberSequence.new(kind.size)
				emitter.Transparency = NumberSequence.new(kind.transparency)
			end
			local slant = look.rainSlant + (look.thunderSlant - look.rainSlant) * thunder
			local falling = (Vector3.new(0, -look.dropSpeed, 0) + Workspace.GlobalWind * slant).Unit
			local flat = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
			local middle = camera.CFrame.Position + flat * AHEAD
			-- Its bottom faces the way the rain falls.
			place.CFrame = CFrame.lookAlong(middle - falling * ABOVE, falling)
				* CFrame.Angles(math.rad(90), 0, 0)
		end

		local drops = Pictures.get("glass")
		local goal = if drops and isRaining and thunder > 0.5 and not Graphics.isLow() then 1 else 0
		local step = delta / GLASS_SECONDS
		glassShare += math.clamp(goal - glassShare, -step, step)
		glass.Visible = drops ~= nil and glassShare > 0
		if drops and glass.Visible then
			glass.Image = drops
			glass.ImageTransparency = 1 - (1 - GLASS_TRANSPARENCY) * glassShare
		end
	end)
end

return PictureRain
