--!strict
-- Who is in this match, their teams, and ending it.
--
-- The first player to arrive makes the server look up its match record. Only players on that record may
-- stay. Playing the island alone in Studio has no record, so then anyone may.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bonus = require(ReplicatedStorage.Shared.Classes.Bonus)
local Contracts = require(ReplicatedStorage.Shared.Contracts)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local Island = require(script.Parent.Island)
local Joining = require(ReplicatedStorage.Shared.Config.Joining)
local MatchScreenState = require(ReplicatedStorage.Shared.MatchScreenState)
local MatchStore = require(ReplicatedStorage.Shared.MatchStore)
local Places = require(ReplicatedStorage.Shared.Config.Places)
local RateLimit = require(ReplicatedStorage.Shared.RateLimit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Roster = require(script.Roster)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Spawner = require(script.Spawner)
local Teleporter = require(ReplicatedStorage.Shared.Teleporter)

-- game.JobId would do, but it's empty in Studio.
local SERVER_ID = HttpService:GenerateGUID(false)

type State = "Waiting" | "Opening" | "Running" | "Refusing" | "Finished"

local playerJoined = Signal.new() :: Signal.Signal<Player>
local playerAway = Signal.new() :: Signal.Signal<number>

local state: State = "Waiting"
local matchId: string? = nil
local roster: Roster.Roster? = nil
local spawner: Spawner.Spawner? = nil
-- User id as text -> class, from the lobby.
local classes: { [string]: string } = {}

-- User ids. Kept when a player leaves, so rejoining doesn't get a knocked-down player back up.
local cannotAct: { [number]: boolean } = {}

local limit = RateLimit.new(Joining.requestLimit, Joining.requestTime)
local actionRemote = Remotes.create("MatchAction")
local resultRemote = Remotes.create("MatchResult")

local function findMatchId(player: Player): string?
	-- Studio's private server id is empty or different from the real one, so there we have to believe
	-- what the player brought along.
	if RunService:IsStudio() then
		local data = player:GetJoinData().TeleportData :: any
		if type(data) == "table" and type(data.matchId) == "string" then
			return data.matchId
		end
		return nil
	end
	local isReserved = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
	return if isReserved then game.PrivateServerId else nil
end

local function open(firstPlayer: Player)
	state = "Opening"
	local id = findMatchId(firstPlayer)
	local teams: { { number } }? = nil

	if id then
		local record, problem = MatchStore:claim(id, SERVER_ID)
		if record == nil then
			warn(`Couldn't open match {id}: {problem}`)
			if problem == "Claimed" then
				-- The server that ran this match is gone, so nobody should try to rejoin it.
				MatchStore:close(id)
			end
			state = "Refusing"
			return
		end
		matchId = id
		teams = record.teams
		classes = record.classes or {}
	elseif not RunService:IsStudio() then
		state = "Refusing"
		return
	end

	roster = Roster.new(teams)
	spawner = Spawner.new(teams, Island.getSpawnPoints)
	state = "Running"
end

local function sendToLobby(players: { Player }, reason: Teleporter.Reason?)
	Teleporter.send(Places.lobby, players, nil, reason)
end

local function admit(player: Player)
	if state == "Waiting" then
		open(player)
	end
	while state == "Opening" do
		task.wait(0.1)
	end
	if player.Parent ~= Players then
		return
	end

	if state ~= "Running" then
		sendToLobby({ player }, "MatchEnded")
	elseif roster and roster:arrive(player.UserId) then
		-- Survival gives them a character.
		playerJoined:fire(player)
	else
		sendToLobby({ player }, "NotInMatch")
	end
end

local function closeRecord()
	if matchId then
		MatchStore:close(matchId)
	end
end

local function getPlayers(): { Player }
	local present = {}
	local current = roster
	if current == nil then
		return present
	end
	for _, player in Players:GetPlayers() do
		if current:isHere(player.UserId) then
			table.insert(present, player)
		end
	end
	return present
end

local function finish(winners: { number })
	if state ~= "Running" then
		return
	end
	state = "Finished"
	-- First, so nobody can come back to a finished match.
	task.spawn(closeRecord)

	for _, player in Players:GetPlayers() do
		local result: MatchScreenState.MatchResult = {
			won = table.find(winners, player.UserId) ~= nil,
			secondsLeft = Joining.resultTime,
		}
		resultRemote:FireClient(player, result)
	end
	task.wait(Joining.resultTime)
	sendToLobby(Players:GetPlayers())
end

local function onAction(player: Player, action: unknown)
	if not limit:allow(player.UserId, os.clock()) then
		return
	end
	if action == "LeaveMatch" then
		sendToLobby({ player })
	elseif action == "EndMatch" and Debug.enabled then
		local everyone = {}
		for _, present in getPlayers() do
			table.insert(everyone, present.UserId)
		end
		finish(everyone)
	end
end

local Match: Contracts.Match = {
	start = function()
		actionRemote.OnServerEvent:Connect(onAction)
		Teleporter.failed:connect(function(player)
			-- Someone who only wanted to leave can keep playing and try again.
			if state ~= "Running" or not (roster and roster:isHere(player.UserId)) then
				player:Kick("Couldn't take you back to the lobby. Please join the game again.")
			end
		end)

		Players.PlayerAdded:Connect(admit)
		Players.PlayerRemoving:Connect(function(player)
			limit:forget(player.UserId)
			if roster and roster:leave(player.UserId) then
				playerAway:fire(player.UserId)
			end
		end)
		-- Players can join before this runs, and PlayerAdded doesn't fire for them.
		for _, player in Players:GetPlayers() do
			task.spawn(admit, player)
		end

		-- Roblox closes the server when nobody is left, and the match ends with it.
		game:BindToClose(closeRecord)
	end,

	getPlayers = getPlayers,

	getTeam = function(userId)
		return if roster then roster:getTeam(userId) else { userId }
	end,

	getClassId = function(userId)
		return classes[tostring(userId)] or Bonus.FREE
	end,

	isAway = function(userId)
		return if roster then roster:isAway(userId) else false
	end,

	setCanAct = function(userId, canAct)
		cannotAct[userId] = if canAct then nil else true
	end,

	canAct = function(userId)
		return cannotAct[userId] == nil
	end,

	getBeach = function(userId)
		return if spawner then spawner:getBeach(userId) else Island.getSpawnPoints()[1]
	end,

	spawn = function(userId, at)
		local player = Players:GetPlayerByUserId(userId)
		if player and spawner then
			spawner:spawn(player, at)
		end
	end,

	retire = function(userId)
		if roster then
			roster:retire(userId)
		end
		task.spawn(function()
			-- First, so the lobby doesn't offer a Rejoin that would be refused.
			if matchId then
				MatchStore:forget(userId)
			end
			local player = Players:GetPlayerByUserId(userId)
			if player then
				sendToLobby({ player })
			end
		end)
	end,

	finish = finish,

	playerJoined = playerJoined,
	playerAway = playerAway,
}

return Match
