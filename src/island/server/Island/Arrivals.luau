--!strict
-- Keeps players out until the ground exists, then lets Roblox place them on the beach.
-- Temporary: delete this once Phases 1 and 6 place players with Island.getSpawnPoints().

local Players = game:GetService("Players")

local Arrivals = {}

function Arrivals.hold()
	Players.CharacterAutoLoads = false
end

local function place(player: Player)
	local ok, problem = pcall(function()
		player:LoadCharacterAsync()
	end)
	-- Fails when the player leaves while loading, which is harmless.
	if not ok then
		warn(`Could not place {player.Name}: {problem}`)
	end
end

function Arrivals.open(spawnPoints: { CFrame }, heightAboveGround: number, parent: Instance)
	for _, spawnPoint in spawnPoints do
		local spawnLocation = Instance.new("SpawnLocation")
		spawnLocation.Anchored = true
		spawnLocation.CanCollide = false
		spawnLocation.CanQuery = false
		spawnLocation.Transparency = 1
		spawnLocation.Duration = 0
		spawnLocation.Size = Vector3.new(4, 1, 4)
		spawnLocation.CFrame = spawnPoint - Vector3.new(0, heightAboveGround, 0)
		spawnLocation.Parent = parent
	end

	Players.CharacterAutoLoads = true
	-- Players who joined during the build have no character yet, or have been falling through the sky.
	for _, player in Players:GetPlayers() do
		task.spawn(place, player)
	end
end

return Arrivals
