--!strict
-- What this player carries, as the server last said.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local Messages = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))
local Players = game:GetService("Players")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Signal = require(Shared:WaitForChild("Signal"))

local BagData = {
	changed = Signal.new() :: Signal.Signal<Messages.BagState>,
}

local state: Messages.BagState = { items = {}, space = Config.bagLimit, limit = Config.bagLimit }

function BagData.get(): Messages.BagState
	return state
end

function BagData.count(item: string): number
	return state.items[item] or 0
end

-- The middle of the player's character, or nil while it's dead.
function BagData.root(): BasePart?
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

function BagData.position(): Vector3?
	local root = BagData.root()
	return if root then root.Position else nil
end

function BagData.isNearFire(): boolean
	local position = BagData.position()
	local fires = Workspace:FindFirstChild(Messages.fires)
	if position and fires then
		for _, fire in fires:GetChildren() do
			if
				fire:IsA("Model")
				and (fire:GetPivot().Position - position).Magnitude <= Config.fire.reach
			then
				return true
			end
		end
	end
	return false
end

function BagData.start()
	Remotes.get("BagState").OnClientEvent:Connect(function(new: Messages.BagState)
		state = new
		BagData.changed:fire(new)
	end)
end

return BagData
