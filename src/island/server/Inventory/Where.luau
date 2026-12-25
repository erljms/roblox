--!strict
-- Where a living player is, as the server sees it.

local Where = {}

function Where.root(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

function Where.position(player: Player): Vector3?
	local root = Where.root(player)
	return if root then root.Position else nil
end

return Where
