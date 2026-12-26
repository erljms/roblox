--!strict
-- Tells the players nearby that someone swings a tool or picks something. Their screens move the arm and let
-- the chips fly, so the server doesn't animate anything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Resources)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Where = require(script.Parent.Where)

local Swings = {}

local remote: RemoteEvent
-- User id -> swings so far, because every next one comes from another direction.
local counts: { [number]: number } = {}

-- `target` is what gets hit, or nil when nothing flies off.
function Swings.send(player: Player, style: string, target: BasePart?)
	local from = Where.position(player)
	if from == nil then
		return
	end
	local count = (counts[player.UserId] or 0) + 1
	counts[player.UserId] = count
	for _, other in Players:GetPlayers() do
		local position = Where.position(other)
		if
			other == player or (position and (position - from).Magnitude < Config.swing.seenFrom)
		then
			remote:FireClient(other, player.Character, style, count, target)
		end
	end
end

function Swings.start()
	remote = Remotes.create("Swing")
	Players.PlayerRemoving:Connect(function(player)
		counts[player.UserId] = nil
	end)
end

return Swings
