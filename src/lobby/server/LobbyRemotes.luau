--!strict
-- Receives players' requests, checks them, and passes them to Lobby. Also sends each player their state
-- whenever it changes.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local Joining = require(ReplicatedStorage.Shared.Config.Joining)
local Lobby = require(script.Parent.Lobby)
local Profiles = require(script.Parent.Profiles)
local RateLimit = require(ReplicatedStorage.Shared.RateLimit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local requestRemote = Remotes.create("LobbyRequest")
local stateRemote = Remotes.create("LobbyState")
local noticeRemote = Remotes.create("LobbyNotice")

local limit = RateLimit.new(Joining.requestLimit, Joining.requestTime)
-- The last state each player got, as text so it's easy to compare.
local lastSent: { [Player]: string } = {}

local LobbyRemotes = {}

local function handle(player: Player, action: unknown, target: unknown)
	if not limit:allow(player.UserId, os.clock()) then
		return
	end

	if action == "LeaveTeam" then
		Lobby.leaveTeam(player)
	elseif action == "LeaveQueue" then
		Lobby.leaveQueue(player)
	elseif action == "Rejoin" then
		Lobby.rejoin(player)
	elseif action == "BuyClass" then
		Lobby.buyClass(player, target)
	elseif action == "ChooseClass" then
		Lobby.chooseClass(player, target)
	elseif action == "TestMoney" and Debug.enabled then
		Profiles.addTestMoney(player.UserId)
	elseif type(target) == "number" and target % 1 == 0 then
		-- The rest are about another player, who has to be in this lobby.
		local other = Players:GetPlayerByUserId(target)
		if other == nil then
			return
		elseif action == "Invite" then
			Lobby.invite(player, other)
		elseif action == "Accept" then
			Lobby.acceptInvite(player, other.UserId)
		elseif action == "Decline" then
			Lobby.declineInvite(player, other.UserId)
		end
	end
end

function LobbyRemotes.start()
	requestRemote.OnServerEvent:Connect(handle)
	Lobby.notice:connect(function(message)
		noticeRemote:FireClient(message.player, message.text)
	end)
end

function LobbyRemotes.sendChanges()
	for _, player in Players:GetPlayers() do
		local state = Lobby.getState(player)
		local text = HttpService:JSONEncode(state)
		if text ~= lastSent[player] then
			lastSent[player] = text
			stateRemote:FireClient(player, state)
		end
	end
end

function LobbyRemotes.forget(player: Player)
	limit:forget(player.UserId)
	lastSent[player] = nil
end

return LobbyRemotes
