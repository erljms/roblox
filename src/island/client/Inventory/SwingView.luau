--!strict
-- Moves the arm and upper body of everyone nearby who chops, mines or picks. The angles come from the
-- config, so there is no animation to upload.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local SwingPose = require(Shared:WaitForChild("Resources"):WaitForChild("SwingPose"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ChipBits = require(script.Parent:WaitForChild("ChipBits"))
local FallingBits = require(script.Parent:WaitForChild("FallingBits"))
local RareSparkle = require(script.Parent:WaitForChild("RareSparkle"))
local ShakeView = require(script.Parent:WaitForChild("ShakeView"))

-- What connects two parts of a character. New characters have AnimationConstraints and old ones Motor6Ds,
-- and both have the same properties.
type Joint = Motor6D
type Moving = { joint: Joint, start: CFrame, isArm: boolean, isStill: boolean }
type Swing = {
	style: Config.SwingStyle,
	-- In radians.
	angle: number,
	startedAt: number,
	target: BasePart?,
	hasHit: boolean,
	moving: { Moving },
}

local SwingView = {}

-- The joints to move, by the part that holds them, for both kinds of Roblox characters.
local SHOULDERS = { "RightUpperArm", "Right Arm" }
local WAISTS = { "UpperTorso" }
-- These stay straight, or the walking animation would bend the tool away.
local STILL = { "RightLowerArm", "RightHand" }

local swings: { [Model]: Swing } = {}

-- The joint that moves this part of the character.
local function jointOf(character: Model, name: string): Joint?
	local part = character:FindFirstChild(name)
	if part == nil then
		return nil
	end
	for _, item in character:GetDescendants() do
		if
			(item:IsA("AnimationConstraint") or item:IsA("Motor6D"))
			and (item :: any).Part1 == part
		then
			return (item :: any) :: Joint
		end
	end
	return nil
end

local function findMoving(character: Model): { Moving }
	local moving: { Moving } = {}
	local function add(names: { string }, isArm: boolean, isStill: boolean)
		for _, name in names do
			local joint = jointOf(character, name)
			if joint then
				table.insert(
					moving,
					{ joint = joint, start = joint.Transform, isArm = isArm, isStill = isStill }
				)
			end
		end
	end
	add(SHOULDERS, true, false)
	add(WAISTS, false, false)
	add(STILL, false, true)
	return moving
end

-- Turned by `degrees` in a plane that is level when `angle` is 0, and upright when it is a quarter turn.
local function along(angle: number, degrees: number): CFrame
	return CFrame.Angles(0, 0, angle) * CFrame.Angles(0, math.rad(degrees), 0)
end

local function goalOf(swing: Swing, moving: Moving, pose: SwingPose.Pose): CFrame
	if moving.isStill then
		return CFrame.identity
	end
	local turn: CFrame
	if moving.isArm then
		-- An arm hangs down. This first lifts it to the left, with the tool pointing forward.
		local lift = CFrame.Angles(0, 0, math.rad(swing.style.drop - 90))
		turn = along(swing.angle, pose.arm) * lift
	else
		turn = along(swing.angle, pose.body) * CFrame.Angles(0, 0, -swing.angle)
	end
	-- Old characters have turned joints. This cancels it out.
	return moving.joint.C0.Rotation:Inverse() * turn * moving.joint.C1.Rotation
end

-- A player who stands still turns to what they hit.
local function faceTarget(character: Model, target: BasePart, share: number)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and humanoid and humanoid.MoveDirection.Magnitude < 0.1 then
		local flat = Vector3.new(target.Position.X, root.Position.Y, target.Position.Z)
		if (flat - root.Position).Magnitude > 0.5 then
			root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, flat), share)
		end
	end
end

local function update(character: Model, swing: Swing, now: number)
	local since = now - swing.startedAt
	local pose = SwingPose.at(swing.style, since)
	if pose == nil or character.Parent == nil then
		swings[character] = nil
		return
	end
	for _, moving in swing.moving do
		local goal = goalOf(swing, moving, pose)
		local from = if pose.isRaising then moving.start else moving.joint.Transform
		moving.joint.Transform = from:Lerp(goal, pose.share)
	end

	local target = swing.target
	if target and target.Parent then
		if pose.isRaising and character == Players.LocalPlayer.Character then
			faceTarget(character, target, pose.share)
		end
		if not swing.hasHit and since >= Config.swing.hitSeconds then
			swing.hasHit = true
			local root = character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				ChipBits.fly(target, root.Position)
				FallingBits.shed(target)
				ShakeView.hit(target, root.Position)
				RareSparkle.burst(target)
			end
		end
	end
end

function SwingView.start()
	FallingBits.start()
	ShakeView.start()
	-- The server sends things that may not have loaded here yet, so all of them can be nil.
	Remotes.get("Swing").OnClientEvent
		:Connect(function(character: Model?, name: string, number: number, target: BasePart?)
			local style = Config.swing.styles[name]
			if character == nil or style == nil then
				return
			end
			swings[character] = {
				style = style,
				angle = math.rad(SwingPose.angle(style, number)),
				startedAt = os.clock(),
				target = target,
				hasHit = false,
				moving = findMoving(character),
			}
		end)
	-- Between the normal animation, which sets the same joints, and the moment they are used.
	RunService.PreSimulation:Connect(function()
		local now = os.clock()
		for character, swing in swings do
			update(character, swing, now)
		end
	end)
end

return SwingView
