--!strict
-- The only place that listens to clients about building. Every value they send is checked here or right where
-- it's used.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Building)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local Grid = require(ReplicatedStorage.Shared.Building.Grid)
local RateLimit = require(ReplicatedStorage.Shared.RateLimit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Match = require(script.Parent.Parent.Match)
local Bauls = require(script.Parent.Bauls)
local DebugTools = require(script.Parent.DebugTools)
local Doors = require(script.Parent.Doors)
local Hammer = require(script.Parent.Hammer)
local Houses = require(script.Parent.Houses)
local Placement = require(script.Parent.Placement)
local Team = require(script.Parent.Team)

type Piece = Houses.Piece

local Requests = {}

local limit = RateLimit.new(Config.requestLimit, Config.requestSeconds)

-- A standing piece that is close enough, or nil. Unless `isAnyones`, it has to be the player's own team's.
local function nearPiece(player: Player, value: any, isAnyones: boolean): (Piece?, string?)
	if typeof(value) ~= "Instance" then
		return nil, nil
	end
	-- Finds nothing for anything that isn't a piece.
	local piece = Houses.pieceOf(value :: any)
	if piece == nil then
		return nil, nil
	end
	if not isAnyones and piece.houseId ~= Team.houseId(player.UserId) then
		return nil, "This isn't your house"
	end
	if not Team.isNear(player, piece.cframe.Position, Config.reach) then
		return nil, "Too far away"
	end
	return piece, nil
end

local function useHammer(player: Player, action: string, value: any): string?
	-- Helping others repair is the only thing anyone can do to a house that isn't theirs.
	local piece, problem = nearPiece(player, value, action == "Repair")
	if piece == nil then
		return problem
	end
	if not Hammer.hasOne(player.UserId) then
		return "You need a martilyo"
	end
	if action == "Repair" then
		return Hammer.repair(player, piece)
	elseif action == "Upgrade" then
		return Hammer.upgrade(player, piece)
	elseif action == "Brace" then
		return Hammer.brace(player, piece)
	end
	return Hammer.takeDown(player, piece)
end

local function moveItems(
	player: Player,
	action: string,
	value: any,
	item: any,
	amount: any
): string?
	local piece, problem = nearPiece(player, value, false)
	if piece == nil then
		return problem
	end
	if type(item) ~= "string" or type(amount) ~= "number" then
		return nil
	end
	if amount % 1 ~= 0 or amount < 1 or amount > Config.baulLimit then
		return nil
	end
	if action == "Put" then
		Bauls.put(player, piece, item, amount)
	else
		Bauls.take(player, piece, item, amount)
	end
	return nil
end

-- Returns what to tell the player, or nil.
local function handle(player: Player, action: any, value: any, item: any, amount: any): string?
	if action == "Start" then
		return Placement.start(player, value)
	elseif action == "Place" then
		local slot = Grid.fromClient(value)
		return if slot then Placement.add(player, slot) else nil
	elseif
		action == "Repair"
		or action == "Upgrade"
		or action == "Brace"
		or action == "TakeDown"
	then
		return useHammer(player, action, value)
	elseif action == "Put" or action == "Take" then
		return moveItems(player, action, value, item, amount)
	elseif action == "Test" and Debug.enabled then
		return DebugTools.run(player, value)
	end
	return nil
end

local function usePrompt(player: Player, prompt: ProximityPrompt): string?
	local model = prompt:FindFirstAncestorOfClass("Model")
	local piece = model and Houses.pieceOf(model)
	-- Roblox trusts the client about where it is, so the distance is checked again.
	if piece == nil or not Team.isNear(player, piece.cframe.Position, Config.promptDistance) then
		return nil
	end
	if prompt.Name == "Open" and piece.slot.kind == "Door" then
		return Doors.open(player, piece)
	elseif prompt.Name == "Lock" and piece.slot.kind == "Door" then
		return Doors.lock(player, piece)
	elseif prompt.Name == "Baul" and piece.storage then
		return Bauls.open(player, piece)
	end
	return nil
end

function Requests.start()
	local requestRemote = Remotes.create("BuildRequest")
	local noticeRemote = Remotes.create("BuildNotice")

	local function mayAct(player: Player): boolean
		return limit:allow(player.UserId, os.clock()) and Match.canAct(player.UserId)
	end
	local function tell(player: Player, text: string?)
		if text then
			noticeRemote:FireClient(player, text)
		end
	end

	requestRemote.OnServerEvent:Connect(function(player, action, value, item, amount)
		if mayAct(player) then
			tell(player, handle(player, action, value, item, amount))
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		if mayAct(player) then
			tell(player, usePrompt(player, prompt))
		end
	end)

	Match.playerJoined:connect(Team.tell)
	Players.PlayerRemoving:Connect(function(player)
		limit:forget(player.UserId)
		Hammer.forget(player.UserId)
	end)
end

return Requests
