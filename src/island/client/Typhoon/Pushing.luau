--!strict
-- Wind and water that push this player. It has to happen here, because each player's device moves its own
-- character. The server decides how strong the wind is and how much the weather hurts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Island = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Cave = require(Shared:WaitForChild("Island"):WaitForChild("Cave"))
local Shape = require(Shared:WaitForChild("Island"):WaitForChild("Shape"))
local Rules = Shared:WaitForChild("Typhoon")
local Messages = require(Rules:WaitForChild("Messages"))
local Wind = require(Rules:WaitForChild("Wind"))
local Weather = require(script.Parent:WaitForChild("Weather"))

local Pushing = {}

local player = Players.LocalPlayer
local flood = Config.flood
local FEET_BELOW_MIDDLE = 3
-- Nothing pushes people closer to a wall than this.
local WALL_GAP = 1.6
-- The flood doesn't carry anyone further out than this far from the shore.
local BEACH = 30
local LOWEST_CAVE_Y = 80

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
params.IgnoreWater = true

-- From nothing to full and back, so the wind doesn't feel like a treadmill.
local function gust(): number
	local now = Workspace:GetServerTimeNow()
	return 0.8 + 0.35 * math.sin(now * 0.9) + 0.15 * math.sin(now * 2.3)
end

local function windPush(): Vector3
	local felt = player:GetAttribute(Messages.windFelt)
	if type(felt) ~= "number" or felt <= 0 then
		return Vector3.zero
	end
	return Weather.windTo() * Wind.push(felt) * gust()
end

-- Out of the iron cave, toward its door.
local function cavePush(position: Vector3): Vector3
	local state = Weather.state()
	if state ~= "Typhoon" and state ~= "Eye" then
		return Vector3.zero
	elseif not Cave.contains(position.X, position.Y, position.Z) then
		return Vector3.zero
	end
	-- The points go from the door inward, so the next one out is the last that is closer to the door.
	local out = Island.cave.points[1]
	for _, point in Island.cave.points do
		if point.x < position.X - 5 then
			out = point
		end
	end
	local away = Vector3.new(out.x - position.X, 0, out.z - position.Z)
	return if away.Magnitude > 1 then away.Unit * Config.cave.pushSpeed else Vector3.zero
end

local function floodPush(position: Vector3): Vector3
	local y = Weather.floodY()
	if y == nil or y - (position.Y - FEET_BELOW_MIDDLE) < flood.carryDepth then
		return Vector3.zero
	elseif Shape.distanceInland(position.X, position.Z) < BEACH then
		return Vector3.zero
	end
	local fromPeak = Vector3.new(position.X - Island.mountain.x, 0, position.Z - Island.mountain.z)
	local speed = if Weather.state() == "Receding" then flood.carrySpeedGoing else flood.carrySpeed
	return if fromPeak.Magnitude > 1 then fromPeak.Unit * speed else Vector3.zero
end

function Pushing.start()
	RunService.Heartbeat:Connect(function(delta)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if character == nil or root == nil or not root:IsA("BasePart") or root.Anchored then
			return
		end
		local position = root.Position
		local push = if position.Y > LOWEST_CAVE_Y
			then windPush() + cavePush(position)
			else windPush() + floodPush(position)
		-- A slow frame must not throw anyone through a wall.
		local step = push * math.min(delta, 0.1)
		if step.Magnitude < 0.001 then
			return
		end
		params.FilterDescendantsInstances = { character }
		local reach = step.Unit * (step.Magnitude + WALL_GAP)
		if Workspace:Raycast(position, reach, params) == nil then
			root.CFrame += step
		end
	end)
end

return Pushing
