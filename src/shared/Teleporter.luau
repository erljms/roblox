--!strict
-- Sends players between the lobby and island, and tries again when a teleport fails. Server only.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Joining = require(ReplicatedStorage.Shared.Config.Joining)
local Signal = require(ReplicatedStorage.Shared.Signal)

-- Why a player is being sent to the lobby, so the lobby can tell them.
export type Reason = "MatchEnded" | "NotInMatch"
-- Players can read and fake this, so never trust it for anything important.
export type TeleportData = { matchId: string?, reason: Reason? }

-- Fires for each player who couldn't be sent after every try. They are still in this server.
local failed = Signal.new() :: Signal.Signal<Player>

-- User id -> tries used by their current teleport.
local tries: { [number]: number } = {}

local function stillHere(players: { Player }): { Player }
	local here = {}
	for _, player in players do
		if player.Parent == Players then
			table.insert(here, player)
		end
	end
	return here
end

local function fail(player: Player)
	tries[player.UserId] = nil
	failed:fire(player)
end

local function attempt(placeId: number, players: { Player }, options: TeleportOptions)
	local ready = {}
	for _, player in stillHere(players) do
		local used = tries[player.UserId] or 0
		if used < Joining.teleportTries then
			tries[player.UserId] = used + 1
			table.insert(ready, player)
		else
			fail(player)
		end
	end
	if #ready == 0 then
		return
	end

	local ok, problem = pcall(function()
		return TeleportService:TeleportAsync(placeId, ready, options)
	end)
	if not ok then
		warn(`Teleport failed: {problem}`)
		task.wait(Joining.teleportRetryTime)
		attempt(placeId, ready, options)
	end
end

local Teleporter = {
	failed = failed,
}

-- With a match id, players go to that match's own server. Without one, to any public server.
-- Waits until Roblox accepts the teleport or every try failed.
function Teleporter.send(placeId: number, players: { Player }, matchId: string?, reason: Reason?)
	if placeId == 0 then
		warn("Config/Places.luau has no id for this place yet, so nobody can travel there")
		for _, player in stillHere(players) do
			fail(player)
		end
		return
	end

	local options = Instance.new("TeleportOptions")
	if matchId then
		options.ReservedServerId = matchId
	end
	local data: TeleportData = { matchId = matchId, reason = reason }
	options:SetTeleportData(data :: any)

	for _, player in players do
		tries[player.UserId] = nil
	end
	attempt(placeId, players, options)
end

-- Roblox can accept a teleport and still fail afterwards, one player at a time.
TeleportService.TeleportInitFailed:Connect(function(instance, result, message, placeId, options)
	local player = instance :: Player
	warn(`Teleport failed for {player.Name}: {result.Name} {message}`)
	task.wait(
		if result == Enum.TeleportResult.Flooded
			then Joining.teleportFloodedTime
			else Joining.teleportRetryTime
	)
	attempt(placeId, { player }, options :: TeleportOptions)
end)

Players.PlayerRemoving:Connect(function(player)
	tries[player.UserId] = nil
end)

return Teleporter
