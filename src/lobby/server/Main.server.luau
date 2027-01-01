--!strict
-- Lobby server entry point: runs once when a lobby server starts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local Joining = require(ReplicatedStorage.Shared.Config.Joining)
local Lobby = require(script.Parent.Lobby)
local LobbyRemotes = require(script.Parent.LobbyRemotes)
local LobbyWorld = require(script.Parent.LobbyWorld)
local Pads = require(script.Parent.Pads)
local Profiles = require(script.Parent.Profiles)

local UPDATE_TIME = 0.25

-- What to tell players who were sent back from an island. See Teleporter.Reason.
local ARRIVAL_NOTICES: { [string]: string } = {
	MatchEnded = "That match has ended.",
	NotInMatch = "You aren't part of that match.",
}

local world = LobbyWorld.build()
local padParts = {}
for _, pad in world.queuePads do
	table.insert(padParts, pad.part)
end
local pads = Pads.new(padParts)

Profiles.start()
LobbyRemotes.start()
world.privatePrompt.Triggered:Connect(Lobby.startPrivateMatch)

local function onPlayerAdded(player: Player)
	local data = player:GetJoinData().TeleportData :: any
	local text = if type(data) == "table" and type(data.reason) == "string"
		then ARRIVAL_NOTICES[data.reason]
		else nil
	if text then
		Lobby.notice:fire({ player = player, text = text })
	end
	Lobby.checkRejoin(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
Players.PlayerRemoving:Connect(function(player)
	Lobby.remove(player)
	LobbyRemotes.forget(player)
	pads:forget(player)
end)

task.spawn(function()
	while true do
		task.wait(Joining.rejoinCheckTime)
		Lobby.checkOffers()
	end
end)

if Debug.enabled then
	print("Lobby server started")
end

while true do
	pads:update(Lobby.joinQueue)
	Lobby.update()
	LobbyRemotes.sendChanges()

	for index, settings in Joining.queues do
		if settings.open then
			local queue = Lobby.getQueueState(index)
			world.queuePads[index].setStatus(
				if queue.secondsLeft
					then `{queue.count}/{queue.size} - starts in {queue.secondsLeft}`
					else `{queue.count}/{queue.size}`
			)
		end
	end
	task.wait(UPDATE_TIME)
end
