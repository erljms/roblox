--!strict
-- What players can do in the lobby: teams, queues, private matches and rejoining. Every function here
-- checks that the player may do it, because players' requests lead straight to them.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Bonus = require(ReplicatedStorage.Shared.Classes.Bonus)
local Joining = require(ReplicatedStorage.Shared.Config.Joining)
local LobbyState = require(ReplicatedStorage.Shared.LobbyState)
local MatchStore = require(ReplicatedStorage.Shared.MatchStore)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local Profiles = require(script.Parent.Profiles)
local Queue = require(script.Parent.Queue)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Teams = require(script.Parent.Teams)
local Teleporter = require(ReplicatedStorage.Shared.Teleporter)

local teams = Teams.new(Joining.teamSize, Joining.inviteTime)
local queues: { Queue.Queue } = {}
for _, settings in Joining.queues do
	table.insert(queues, Queue.new(settings.size, settings.startAt, Joining.countdown))
end

-- User ids. Traveling players can't do anything else until they leave or the trip fails.
local traveling: { [number]: boolean } = {}
local canRejoin: { [number]: boolean } = {}

local notice = Signal.new() :: Signal.Signal<{ player: Player, text: string }>

local Lobby = {
	-- A short message for one player.
	notice = notice,
}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function tell(userIds: { number }, text: string)
	for _, userId in userIds do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			notice:fire({ player = player, text = text })
		end
	end
end

local function findQueue(userId: number): Queue.Queue?
	for _, queue in queues do
		if queue:has(userId) then
			return queue
		end
	end
	return nil
end

-- Takes the player's whole team out, because a team queues together.
local function leaveQueue(userId: number)
	local queue = findQueue(userId)
	if queue then
		queue:remove(userId)
	end
end

local function launch(groups: { Queue.Group })
	local userIds: { number } = {}
	local players: { Player } = {}
	for _, group in groups do
		for _, userId in group do
			local player = Players:GetPlayerByUserId(userId)
			if player then
				table.insert(userIds, userId)
				table.insert(players, player)
				traveling[userId] = true
			end
		end
	end

	if #players == 0 then
		return
	end

	Profiles.waitFor(userIds)
	local classes: { [string]: string } = {}
	for _, userId in userIds do
		classes[tostring(userId)] = Profiles.classOf(userId)
		if not Profiles.isReady(userId) then
			local class = Bonus.find(Profiles.classOf(userId))
			local name = if class then class.name else Bonus.FREE
			tell({ userId }, `Some of your classes didn't load, so you play as {name} this time.`)
		end
	end

	local matchId = HttpService:GenerateGUID(false)
	if not MatchStore:create(matchId, groups, classes) then
		for _, userId in userIds do
			traveling[userId] = nil
		end
		tell(userIds, "Couldn't start the match. Please try again.")
		return
	end
	for _, userId in userIds do
		task.spawn(MatchStore.remember, MatchStore, userId, matchId)
	end
	Teleporter.send(Places.island, players, matchId)
end

-- The player's team if they may start something for it, or nil after telling them why not.
local function getTeamToStart(player: Player): { number }?
	local userId = player.UserId
	if traveling[userId] then
		return nil
	end
	if not teams:isLeader(userId) then
		tell({ userId }, "Only your team leader can do that.")
		return nil
	end
	return teams:getMembers(userId)
end

function Lobby.joinQueue(player: Player, queueIndex: number)
	local queue = queues[queueIndex]
	if not Joining.queues[queueIndex].open then
		tell({ player.UserId }, "This queue opens later.")
		return
	end
	local team = getTeamToStart(player)
	if team == nil or queue:has(player.UserId) then
		return
	end
	leaveQueue(player.UserId)
	if not queue:add(team) then
		tell(team, "There isn't enough room in that queue. Try again soon.")
	end
end

function Lobby.leaveQueue(player: Player)
	leaveQueue(player.UserId)
end

function Lobby.startPrivateMatch(player: Player)
	local team = getTeamToStart(player)
	if team then
		leaveQueue(player.UserId)
		launch({ team })
	end
end

function Lobby.invite(player: Player, invited: Player)
	if traveling[player.UserId] or traveling[invited.UserId] then
		return
	end
	if teams:invite(player.UserId, invited.UserId, now()) then
		tell({ player.UserId }, `Invited {invited.DisplayName}.`)
	else
		tell({ player.UserId }, `You can't invite {invited.DisplayName} right now.`)
	end
end

function Lobby.acceptInvite(player: Player, fromUserId: number)
	if traveling[player.UserId] or traveling[fromUserId] then
		return
	end
	if teams:accept(fromUserId, player.UserId, now()) then
		-- The team changed, and queues only hold whole teams.
		leaveQueue(player.UserId)
		leaveQueue(fromUserId)
		tell(teams:getMembers(player.UserId), `{player.DisplayName} joined the team.`)
	else
		tell({ player.UserId }, "That invite isn't available anymore.")
	end
end

function Lobby.declineInvite(player: Player, fromUserId: number)
	teams:decline(fromUserId, player.UserId)
end

function Lobby.leaveTeam(player: Player)
	if not traveling[player.UserId] then
		leaveQueue(player.UserId)
		teams:leave(player.UserId)
	end
end

-- `class` comes from a client, so it can be anything.
function Lobby.buyClass(player: Player, class: unknown)
	if traveling[player.UserId] then
		return
	end
	local text = Profiles.buy(player.UserId, class)
	if text then
		tell({ player.UserId }, text)
	end
end

function Lobby.chooseClass(player: Player, class: unknown)
	if traveling[player.UserId] then
		return
	end
	local text = Profiles.choose(player.UserId, class)
	if text then
		tell({ player.UserId }, text)
	end
end

function Lobby.rejoin(player: Player)
	local userId = player.UserId
	if traveling[userId] or not canRejoin[userId] then
		return
	end
	traveling[userId] = true
	leaveQueue(userId)
	-- Look again, because the match may have ended since the button appeared.
	local matchId, isSure = MatchStore:findFor(userId)
	if matchId then
		Teleporter.send(Places.island, { player }, matchId)
	elseif not isSure then
		traveling[userId] = nil
		tell({ userId }, "Couldn't reach your match. Please try again.")
	else
		traveling[userId] = nil
		canRejoin[userId] = nil
		tell({ userId }, "That match has ended.")
	end
end

-- Waits for the store, so run it in its own thread.
function Lobby.checkRejoin(player: Player)
	local matchId, isSure = MatchStore:findFor(player.UserId)
	-- Without an answer nothing changes, or a short outage would take away a real match.
	if isSure and player.Parent == Players then
		canRejoin[player.UserId] = if matchId then true else nil
	end
end

-- Call this now and then. An island closes some time after its last player arrives here, so the first look is
-- too early to see that their match ended.
function Lobby.checkOffers()
	for userId in canRejoin do
		local player = Players:GetPlayerByUserId(userId)
		if player and not traveling[userId] then
			task.spawn(Lobby.checkRejoin, player)
		end
	end
end

function Lobby.remove(player: Player)
	local userId = player.UserId
	leaveQueue(userId)
	teams:leave(userId)
	traveling[userId] = nil
	canRejoin[userId] = nil
end

-- Call this regularly. Launches the queues that are ready.
function Lobby.update()
	for _, queue in queues do
		local groups = queue:takeReady(now())
		if groups then
			task.spawn(launch, groups)
		end
	end
end

local function getQueueState(queue: Queue.Queue): LobbyState.QueueState
	local secondsLeft = queue:secondsLeft(now())
	return {
		size = queue.size,
		count = queue:count(),
		secondsLeft = if secondsLeft then math.ceil(secondsLeft) else nil,
	}
end

function Lobby.getQueueState(queueIndex: number): LobbyState.QueueState
	return getQueueState(queues[queueIndex])
end

function Lobby.getState(player: Player): LobbyState.LobbyState
	local userId = player.UserId
	local queue = findQueue(userId)
	return {
		team = teams:getMembers(userId),
		invites = teams:getInvites(userId, now()),
		queue = if queue then getQueueState(queue) else nil,
		canRejoin = canRejoin[userId] == true,
		traveling = traveling[userId] == true,
		profile = Profiles.getState(userId),
	}
end

Teleporter.failed:connect(function(player)
	traveling[player.UserId] = nil
	tell({ player.UserId }, "Couldn't reach the island. Please try again.")
	-- If their match did start, they can still get in with Rejoin.
	Lobby.checkRejoin(player)
end)

return Lobby
