--!strict
-- Puts players on the island. The island place doesn't spawn characters by itself, so nobody appears
-- before the ground exists.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Joining = require(ReplicatedStorage.Shared.Config.Joining)
local SpawnPlan = require(script.Parent.SpawnPlan)

-- The island's spawn points come in blocks of this many, close together.
local BLOCK_SIZE = 5

export type Spawner = {
	-- Spawns the player, and again a few seconds after each death. Phase 6 takes over what dying does.
	add: (self: Spawner, player: Player) -> (),
	-- The player's own place on the beach.
	getBeach: (self: Spawner, userId: number) -> CFrame,
	-- A new character at this place.
	spawn: (self: Spawner, player: Player, at: CFrame) -> (),
}

local Spawner = {}

-- `getSpawnPoints` may wait until the island is built. Without teams, everyone is treated as solo.
function Spawner.new(teams: { { number } }?, getSpawnPoints: () -> { CFrame }): Spawner
	local shuffled = if teams then table.clone(teams) else {}
	Random.new():Shuffle(shuffled)
	local places: { [number]: number }? = nil

	local function getSpawnPoint(userId: number): CFrame
		local spawnPoints = getSpawnPoints()
		local assigned = places or SpawnPlan.assign(shuffled, #spawnPoints, BLOCK_SIZE)
		places = assigned
		return spawnPoints[assigned[userId] or math.random(#spawnPoints)]
	end

	local function spawnAt(player: Player, place: CFrame)
		if player.Parent ~= Players then
			return
		end
		player:LoadCharacterAsync()
		local character = player.Character
		if character then
			character:PivotTo(place)
		end
	end

	local function spawnCharacter(player: Player)
		spawnAt(player, getSpawnPoint(player.UserId))
	end

	return {
		add = function(_self, player)
			player.CharacterAdded:Connect(function(character)
				local humanoid = character:WaitForChild("Humanoid", 10)
				if humanoid and humanoid:IsA("Humanoid") then
					humanoid.Died:Once(function()
						task.wait(Joining.respawnTime)
						spawnCharacter(player)
					end)
				end
			end)
			spawnCharacter(player)
		end,

		getBeach = function(_self, userId)
			return getSpawnPoint(userId)
		end,

		spawn = function(_self, player, at)
			spawnAt(player, at)
		end,
	}
end

return Spawner
