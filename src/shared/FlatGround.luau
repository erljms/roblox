--!strict
-- Temporary flat ground with a spawn. Delete this file once Phase 1 (lobby) and Phase 2 (island) both
-- make their own.

local Workspace = game:GetService("Workspace")

local SIZE = Vector3.new(512, 4, 512)
local SPAWN_SIZE = Vector3.new(12, 1, 12)

local FlatGround = {}

-- The top of the ground is at height 0.
function FlatGround.build(color: Color3)
	-- Studio's Baseplate template comes with its own floor and spawn, which would overlap ours.
	for _, child in Workspace:GetChildren() do
		if child.Name == "Baseplate" or child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end

	local ground = Instance.new("Part")
	ground.Name = "FlatGround"
	ground.Anchored = true
	ground.Size = SIZE
	ground.Position = Vector3.new(0, -SIZE.Y / 2, 0)
	ground.Color = color
	ground.TopSurface = Enum.SurfaceType.Smooth
	ground.Parent = Workspace

	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Anchored = true
	spawnLocation.Size = SPAWN_SIZE
	spawnLocation.Position = Vector3.new(0, SPAWN_SIZE.Y / 2, 0)
	spawnLocation.Parent = Workspace
end

return FlatGround
