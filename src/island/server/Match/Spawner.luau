--!strict
-- Puts players on the island, when Survival asks for it. The island place doesn't spawn characters by itself,
-- so nobody appears before the ground exists.

local Players = game:GetService("Players")

local SpawnPlan = require(script.Parent.SpawnPlan)

-- The island's spawn points come in blocks of this many, close together.
local BLOCK_SIZE = 5

export type Spawner = {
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
		-- Remembered, so someone without a team also keeps the same place.
		local index = assigned[userId] or math.random(#spawnPoints)
		assigned[userId] = index
		return spawnPoints[index]
	end

	return {
		getBeach = function(_self, userId)
			return getSpawnPoint(userId)
		end,

		spawn = function(_self, player, at)
			if player.Parent ~= Players then
				return
			end
			player:LoadCharacterAsync()
			local character = player.Character
			if character then
				character:PivotTo(at)
			end
		end,
	}
end

return Spawner
