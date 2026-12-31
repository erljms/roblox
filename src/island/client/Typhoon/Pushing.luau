--!strict
-- Wind that slows or helps this player, and water that carries them. It has to happen here, because each player's
-- device moves its own character. The server decides how strong the wind is, when someone stumbles, and how
-- much the weather hurts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Beach = require(Shared:WaitForChild("Config"):WaitForChild("Beach"))
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Island = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Money = require(Shared:WaitForChild("Config"):WaitForChild("Money"))
local Cave = require(Shared:WaitForChild("Island"):WaitForChild("Cave"))
local Shape = require(Shared:WaitForChild("Island"):WaitForChild("Shape"))
local Rules = Shared:WaitForChild("Typhoon")
local Messages = require(Rules:WaitForChild("Messages"))
local Wind = require(Rules:WaitForChild("Wind"))
local BagData = require(script.Parent.Parent:WaitForChild("Inventory"):WaitForChild("BagData"))
local Stumbling = require(script.Parent:WaitForChild("Stumbling"))
local Weather = require(script.Parent:WaitForChild("Weather"))

local Pushing = {}

local player = Players.LocalPlayer
local flood = Config.flood
local sea = Beach.sea
local FEET_BELOW_MIDDLE = 3
-- Nothing pushes people closer to a wall than this.
local WALL_GAP = 1.6
-- The flood doesn't carry anyone further out than this far from the shore.
local BEACH = 30
local LOWEST_CAVE_Y = 80
-- The wind does nothing to people who swim, climb or sit.
local NO_WIND: { [Enum.HumanoidStateType]: boolean } = {
	[Enum.HumanoidStateType.Swimming] = true,
	[Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Seated] = true,
	[Enum.HumanoidStateType.Dead] = true,
}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
params.IgnoreWater = true

-- From nothing to full and back, so the wind doesn't feel like a treadmill.
local function gust(): number
	local now = Workspace:GetServerTimeNow()
	return 0.8 + 0.35 * math.sin(now * 0.9) + 0.15 * math.sin(now * 2.3)
end

-- Only ever along the way they walk, so nobody who stands still moves.
local function windChange(humanoid: Humanoid): Vector3
	local walking = humanoid.MoveDirection
	if walking.Magnitude < 0.1 or NO_WIND[humanoid:GetState()] then
		return Vector3.zero
	end
	local speed = walking * humanoid.WalkSpeed
	if Stumbling.isDown(player) then
		return speed * -Config.wind.stumble.slow
	end
	local felt = player:GetAttribute(Messages.windFelt)
	if type(felt) ~= "number" or felt <= 0 then
		return Vector3.zero
	end
	return speed * Wind.speedChange(felt, walking.Unit:Dot(Weather.windTo())) * gust()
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

-- A salbabida helps while it is in the bag.
local function carryShare(): number
	return if BagData.count(Money.salbabida.item) > 0 then Money.salbabida.carryShare else 1
end

local function floodPush(position: Vector3): Vector3
	local y = Weather.floodY()
	if y == nil or y - (position.Y - FEET_BELOW_MIDDLE) < flood.carryDepth then
		return Vector3.zero
	elseif Shape.distanceInland(position.X, position.Z) < BEACH then
		return Vector3.zero
	end
	local fromPeak = Vector3.new(position.X - Island.mountain.x, 0, position.Z - Island.mountain.z)
	local speed = carryShare()
		* (if Weather.state() == "Receding" then flood.carrySpeedGoing else flood.carrySpeed)
	return if fromPeak.Magnitude > 1 then fromPeak.Unit * speed else Vector3.zero
end

-- The sea that comes back before a typhoon carries away whoever it caught on the bare sand.
local function seaPush(position: Vector3): Vector3
	local at = player:GetAttribute(Messages.sweptAt)
	local passed = if type(at) == "number" then Workspace:GetServerTimeNow() - at else math.huge
	local out = Vector3.new(position.X, 0, position.Z)
	if passed > sea.sweepSeconds or out.Magnitude < 1 then
		return Vector3.zero
	end
	return out.Unit * sea.sweepSpeed * (1 - passed / sea.sweepSeconds)
end

function Pushing.start()
	RunService.Heartbeat:Connect(function(delta)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if
			character == nil
			or humanoid == nil
			or root == nil
			or not root:IsA("BasePart")
			or root.Anchored
		then
			return
		end
		local position = root.Position
		local push = if position.Y > LOWEST_CAVE_Y
			then windChange(humanoid) + cavePush(position)
			else windChange(humanoid) + floodPush(position) + seaPush(position)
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
