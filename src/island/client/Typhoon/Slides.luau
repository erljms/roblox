--!strict
-- How a landslide looks: a warning, shaking ground, and then the mud slides down.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Messages = require(Shared:WaitForChild("Typhoon"):WaitForChild("Messages"))
local Ui = require(Shared:WaitForChild("Ui"))

local Mud = require(script.Parent:WaitForChild("Mud"))

local Slides = {}

local look = Config.look
local SLIDE_SECONDS = look.mud.slideSeconds
local SHAKE = 0.35

local random = Random.new()

local function distanceTo(middle: Vector3): number
	local camera = Workspace.CurrentCamera
	return if camera then (camera.CFrame.Position - middle).Magnitude else math.huge
end

local function shake(middle: Vector3, seconds: number)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil then
		return
	end
	local endsAt = os.clock() + seconds
	while os.clock() < endsAt and humanoid.Parent do
		local strength = SHAKE * math.clamp(1 - distanceTo(middle) / look.shakeReach, 0, 1)
		humanoid.CameraOffset = Vector3.new(
			random:NextNumber(-strength, strength),
			random:NextNumber(-strength, strength),
			0
		)
		task.wait()
	end
	humanoid.CameraOffset = Vector3.zero
end

function Slides.start(screen: ScreenGui)
	local box = Ui.panel("LandslideWarning", 420, screen)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.4)
	box.BackgroundColor3 = Ui.colors.warning
	box.Visible = false
	Ui.scale(box)
	Ui.text("The ground is rumbling! LANDSLIDE! Get off the slope", 20, 1, box)
	local warnings = 0

	Remotes.get(Messages.landslide).OnClientEvent
		:Connect(function(middle: Vector3, reach: number, seconds: number)
			if distanceTo(middle) > look.shakeReach * 2 then
				return
			end
			if distanceTo(middle) < look.mud.showDistance then
				task.spawn(Mud.slide, middle, reach)
			end
			task.spawn(shake, middle, seconds + SLIDE_SECONDS)
			if distanceTo(middle) < look.shakeReach then
				warnings += 1
				box.Visible = true
				task.wait(seconds)
				warnings -= 1
				box.Visible = warnings > 0
			end
		end)
end

return Slides
