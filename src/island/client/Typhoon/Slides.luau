--!strict
-- How a landslide looks: the ground shakes and pebbles roll, and then the big rocks come down.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Island = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Shape = require(Shared:WaitForChild("Island"):WaitForChild("Shape"))
local Messages = require(Shared:WaitForChild("Typhoon"):WaitForChild("Messages"))
local Ui = require(Shared:WaitForChild("Ui"))

type Rock = { part: Part, across: number, delay: number, size: number }

local Slides = {}

local look = Config.look
local ROCK_COLOR = Color3.fromRGB(110, 80, 58)
local PEBBLE_SIZE = 0.8
local FALL_SECONDS = 2.5
local STAY_SECONDS = 6
local SHAKE = 0.35

local random = Random.new()

local function makeRocks(amount: number, reach: number, smallest: number, biggest: number): { Rock }
	local rocks: { Rock } = {}
	for _ = 1, amount do
		local size = random:NextNumber(smallest, biggest)
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Material = Enum.Material.Slate
		part.Color = ROCK_COLOR
		part.Size = Vector3.new(size, size * 0.8, size * 0.9)
		part.CFrame = CFrame.new(0, -500, 0)
		part.Parent = Workspace
		table.insert(rocks, {
			part = part,
			across = random:NextNumber(-reach, reach),
			delay = random:NextNumber(0, 0.4),
			size = size,
		})
	end
	return rocks
end

-- Rolls rocks down through the place. They follow the ground.
local function roll(middle: Vector3, reach: number, rocks: { Rock }, seconds: number)
	local down = Vector3.new(middle.X - Island.mountain.x, 0, middle.Z - Island.mountain.z)
	down = if down.Magnitude > 1 then down.Unit else Vector3.xAxis
	local side = down:Cross(Vector3.yAxis)
	local passed = 0
	while passed < seconds do
		passed += task.wait()
		for _, rock in rocks do
			local share = math.clamp((passed / seconds - rock.delay) / (1 - rock.delay), 0, 1)
			local at = middle + side * rock.across + down * (share * 2 - 1) * reach
			local y = Shape.heightAt(at.X, at.Z) + rock.size * 0.35
			rock.part.CFrame = CFrame.new(at.X, y, at.Z)
				* CFrame.fromAxisAngle(side, -share * reach * 2 / rock.size)
		end
	end
end

local function clear(rocks: { Rock })
	for _, rock in rocks do
		rock.part:Destroy()
	end
end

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
			local isPhone = DeviceSpeed.isPhone()
			local amount = if isPhone then look.phoneRocks else look.rocks
			local isClose = distanceTo(middle) < look.shakeReach
			if isClose then
				warnings += 1
				box.Visible = true
			end
			task.spawn(shake, middle, seconds + FALL_SECONDS)

			local pebbles = makeRocks(amount, reach, PEBBLE_SIZE * 0.5, PEBBLE_SIZE)
			roll(middle, reach, pebbles, seconds)
			clear(pebbles)
			if isClose then
				warnings -= 1
				box.Visible = warnings > 0
			end
			local rocks = makeRocks(amount, reach, 4, 10)
			roll(middle, reach, rocks, FALL_SECONDS)
			task.wait(STAY_SECONDS)
			clear(rocks)
		end)
end

return Slides
