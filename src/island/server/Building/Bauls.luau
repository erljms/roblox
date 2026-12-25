--!strict
-- Looking into a baul, and moving things between it and a bag.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildMessages = require(ReplicatedStorage.Shared.Building.Messages)
local Config = require(ReplicatedStorage.Shared.Config.Building)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Houses = require(script.Parent.Houses)
local Inventory = require(script.Parent.Parent.Inventory)
local Team = require(script.Parent.Team)

type Piece = Houses.Piece

local Bauls = {}

local stateRemote: RemoteEvent

function Bauls.start()
	stateRemote = Remotes.create("BaulState")
end

function Bauls.setUp(piece: Piece)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Baul"
	prompt.ObjectText = "Baul"
	prompt.ActionText = "Open"
	prompt.MaxActivationDistance = Config.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = piece.model:FindFirstChildWhichIsA("BasePart")
end

local function send(player: Player, piece: Piece, isOpening: boolean)
	local storage = piece.storage
	if storage == nil then
		return
	end
	local bag: { [string]: number } = {}
	for _, item in Config.baulItems do
		local amount = Inventory.count(player.UserId, item)
		if amount > 0 then
			bag[item] = amount
		end
	end
	local state: BuildMessages.BaulState = {
		model = piece.model,
		contents = storage:contents(),
		space = storage:space(),
		bag = bag,
		isOpening = isOpening,
	}
	stateRemote:FireClient(player, state)
end

-- Teammates who are looking into the same baul see the change too.
local function sendToTeam(piece: Piece)
	for _, player in Players:GetPlayers() do
		if Team.houseId(player.UserId) == piece.houseId then
			send(player, piece, false)
		end
	end
end

function Bauls.open(player: Player, piece: Piece): string?
	if Team.houseId(player.UserId) ~= piece.houseId then
		return "This isn't your baul"
	end
	send(player, piece, true)
	return nil
end

-- Moves as much as fits, up to `amount`.
function Bauls.put(player: Player, piece: Piece, item: string, amount: number)
	local storage = piece.storage
	if storage == nil or table.find(Config.baulItems, item) == nil then
		return
	end
	local moved = math.min(amount, Inventory.count(player.UserId, item), storage:space())
	if moved >= 1 and Inventory.take(player.UserId, item, moved) then
		storage:put(item, moved)
		sendToTeam(piece)
	end
end

function Bauls.take(player: Player, piece: Piece, item: string, amount: number)
	local storage = piece.storage
	if storage == nil then
		return
	end
	local moved = math.min(amount, storage:count(item))
	if moved < 1 or not storage:take(item, moved) then
		return
	end
	-- What doesn't fit in the bag goes back. It always fits, because it just came out.
	storage:put(item, moved - Inventory.give(player.UserId, item, moved))
	sendToTeam(piece)
	-- An empty one on the ground has done its job, and no longer counts for the limit.
	if piece.isLoose and storage:space() == Config.baulLimit then
		Houses.remove(piece)
	end
end

return Bauls
