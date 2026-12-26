--!strict
-- Short messages about the weather to some players.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Messages = require(ReplicatedStorage.Shared.Typhoon.Messages)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Match = require(script.Parent.Parent.Match)

local Notices = {}

local remote: RemoteEvent? = nil

function Notices.start()
	remote = Remotes.create(Messages.notice)
end

function Notices.send(player: Player, text: string)
	if remote then
		remote:FireClient(player, text)
	end
end

-- A house's id is the user id of someone in its team.
function Notices.sendToHouse(houseId: number, text: string)
	for _, userId in Match.getTeam(houseId) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			Notices.send(player, text)
		end
	end
end

return Notices
