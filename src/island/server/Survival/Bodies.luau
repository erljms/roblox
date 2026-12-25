--!strict
-- Characters: making one, lying down, getting up and vanishing. Only our own health counts, so Roblox's stays
-- full.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Survival)
local Messages = require(ReplicatedStorage.Shared.Survival.Messages)

local Match = require(script.Parent.Parent.Match)

local Bodies = {}

local function humanoidOf(userId: number): Humanoid?
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

-- Nil when there is no character, or when it died by itself, such as by falling out of the world.
function Bodies.root(userId: number): BasePart?
	local humanoid = humanoidOf(userId)
	local character = humanoid and humanoid.Parent
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Waits until the character is there. False when that didn't work.
function Bodies.make(userId: number, at: CFrame): boolean
	local look = at.LookVector * Vector3.new(1, 0, 1)
	local upright = if look.Magnitude > 0.01
		then CFrame.lookAlong(at.Position, look)
		else CFrame.new(at.Position)
	local ok, problem = pcall(Match.spawn, userId, upright)
	if not ok then
		warn(`Couldn't make a character: {problem}`)
	end
	return Bodies.root(userId) ~= nil
end

local function addPrompt(root: BasePart)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = Messages.helpPrompt
	prompt.ActionText = "Tulungan"
	prompt.ObjectText = "Knocked down"
	prompt.HoldDuration = Config.helping.seconds
	prompt.MaxActivationDistance = Config.helping.reach
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
end

-- They can't do anything, but wind and water still move them.
function Bodies.lieDown(userId: number)
	local humanoid, root = humanoidOf(userId), Bodies.root(userId)
	if humanoid and root then
		humanoid.PlatformStand = true
		addPrompt(root)
	end
end

function Bodies.getUp(userId: number)
	local humanoid, root = humanoidOf(userId), Bodies.root(userId)
	if humanoid and root then
		humanoid.PlatformStand = false
		local prompt = root:FindFirstChild(Messages.helpPrompt)
		if prompt then
			prompt:Destroy()
		end
	end
end

function Bodies.vanish(userId: number)
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	if player and character then
		player.Character = nil
		character:Destroy()
	end
end

return Bodies
