--!strict
-- Lightning in stronger typhoons: a jagged bolt far away at a random spot, and a soft flash. It is only for looks,
-- and never hurts anyone or starts a fire.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Cave = require(Shared:WaitForChild("Island"):WaitForChild("Cave"))
local Shape = require(Shared:WaitForChild("Island"):WaitForChild("Shape"))
local Signal = require(Shared:WaitForChild("Signal"))
local Bolt = require(Shared:WaitForChild("Typhoon"):WaitForChild("Bolt"))
local Weather = require(script.Parent:WaitForChild("Weather"))

local Lightning = {
	-- Fires with the place where a bolt hits the ground.
	struck = Signal.new() :: Signal.Signal<Vector3>,
}

local look = Config.look
-- Soft on purpose, and far apart, because strong fast flashes can hurt people.
local FLASH = 0.1
local FLASH_TINT = Color3.fromRGB(222, 226, 255)
local COLOR = Color3.fromRGB(196, 210, 255)
local AWAY = CFrame.new(0, -500, 0)
-- Most bolts are in view: at most this far to the side of where the camera looks.
local SIDE = math.rad(70)

local random = Random.new()
local parts: { BasePart } = {}

local function makeParts()
	local folder = Instance.new("Folder")
	folder.Name = "LightningBolt"
	for _ = 1, Bolt.LINES do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = COLOR
		part.CFrame = AWAY
		part.Parent = folder
		table.insert(parts, part)
	end
	folder.Parent = Workspace
end

local function strike(camera: CFrame)
	local facing = math.atan2(camera.LookVector.X, camera.LookVector.Z)
	local turn = facing + random:NextNumber(-SIDE, SIDE)
	local distance = random:NextNumber(look.boltDistance[1], look.boltDistance[2])
	local x = camera.Position.X + math.sin(turn) * distance
	local z = camera.Position.Z + math.cos(turn) * distance
	local ground = math.max(Shape.heightAt(x, z), Weather.floodY() or 0, 0)
	local lines = Bolt.lines({ x = x, y = ground, z = z }, look.boltHeight, function()
		return random:NextNumber()
	end)
	for index, line in lines do
		local from = Vector3.new(line.from.x, line.from.y, line.from.z)
		local to = Vector3.new(line.to.x, line.to.y, line.to.z)
		local part = parts[index]
		-- A little longer, so there are no gaps at the corners.
		part.Size = Vector3.new(line.width, line.width, (to - from).Magnitude + line.width * 0.6)
		part.CFrame = CFrame.lookAt((from + to) / 2, to)
	end

	Lightning.struck:fire(Vector3.new(x, ground, z))

	local startedAt = os.clock()
	while true do
		local share = (os.clock() - startedAt) / look.boltSeconds
		if share >= 1 then
			break
		end
		for _, part in parts do
			-- Stays for a moment and then fades once. It never flickers.
			part.Transparency = math.clamp((share - 0.25) / 0.75, 0, 1)
		end
		RunService.Heartbeat:Wait()
	end
	for _, part in parts do
		part.CFrame = AWAY
	end
end

function Lightning.start()
	makeParts()
	local flash = Instance.new("ColorCorrectionEffect")
	flash.Name = "Lightning"
	flash.Parent = Lighting
	task.spawn(function()
		while true do
			task.wait(random:NextNumber(look.lightningSeconds[1], look.lightningSeconds[2]))
			local camera = Workspace.CurrentCamera
			-- Not before the sky is dark.
			if camera == nil or Weather.state() ~= "Typhoon" or Weather.thunder() < 0.9 then
				continue
			end
			local at = camera.CFrame.Position
			if Cave.contains(at.X, at.Y, at.Z) then
				continue
			end
			if not GuiService.ReducedMotionEnabled then
				flash.Brightness = FLASH
				flash.TintColor = FLASH_TINT
				TweenService:Create(flash, TweenInfo.new(look.boltSeconds), {
					Brightness = 0,
					TintColor = Color3.new(1, 1, 1),
				}):Play()
			end
			strike(camera.CFrame)
		end
	end)
end

return Lightning
