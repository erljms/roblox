--!strict
-- Opening and locking doors.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Building)
local Grid = require(ReplicatedStorage.Shared.Building.Grid)
local PieceModels = require(ReplicatedStorage.Shared.Building.PieceModels)
local Rooms = require(ReplicatedStorage.Shared.Building.Rooms)

local Houses = require(script.Parent.Houses)
local Team = require(script.Parent.Team)

type Piece = Houses.Piece

local Doors = {}

local function leafOf(piece: Piece): BasePart
	return piece.model:FindFirstChild("Leaf") :: BasePart
end

local function addPrompt(name: string, key: Enum.KeyCode, offset: number, parent: Instance)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ObjectText = "Door"
	prompt.KeyboardKeyCode = key
	prompt.UIOffset = Vector2.new(0, offset)
	prompt.MaxActivationDistance = Config.promptDistance
	-- Works from both sides of the wall.
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
end

local function show(piece: Piece)
	local leaf = leafOf(piece)
	leaf.CFrame = PieceModels.leafCFrame(piece.cframe, piece.isOpen)
	-- An open door would be in the way of whoever walks past it.
	leaf.CanCollide = not piece.isOpen
	local open = leaf:FindFirstChild("Open") :: ProximityPrompt
	open.ActionText = if piece.isOpen then "Close" else "Open"
	local lock = leaf:FindFirstChild("Lock") :: ProximityPrompt
	lock.ActionText = if piece.isLocked then "Unlock" else "Lock"
end

function Doors.setUp(piece: Piece)
	local leaf = leafOf(piece)
	addPrompt("Open", Enum.KeyCode.E, 0, leaf)
	-- The client hides this one from other teams.
	addPrompt("Lock", Enum.KeyCode.G, 80, leaf)
	show(piece)
end

-- True when someone stands where the only ways out are doors.
local function isInside(player: Player, piece: Piece): boolean
	local house = Houses.get(piece.houseId)
	local position = Team.position(player)
	if house == nil or position == nil then
		return false
	end
	local x, z, storey = Grid.cellAt(house.place, position.X, position.Y, position.Z)
	return Rooms.enclosed(house.slots, false)[Rooms.cellKey(x, z, storey)] == true
end

-- Returns what to tell the player, or nil when it worked.
function Doors.open(player: Player, piece: Piece): string?
	local isTeam = Team.houseId(player.UserId) == piece.houseId
	-- From the inside a lock doesn't matter, so nobody can be shut in.
	if piece.isLocked and not isTeam and not isInside(player, piece) then
		return "This door is locked"
	end
	piece.isOpen = not piece.isOpen
	show(piece)
	return nil
end

function Doors.lock(player: Player, piece: Piece): string?
	if Team.houseId(player.UserId) ~= piece.houseId then
		return "This isn't your door"
	end
	piece.isLocked = not piece.isLocked
	if piece.isLocked then
		piece.isOpen = false
	end
	show(piece)
	return nil
end

return Doors
