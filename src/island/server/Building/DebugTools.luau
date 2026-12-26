--!strict
-- Test buttons, only while Debug.enabled is on: free items, damage, rain, and a full island of houses.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Grid = require(ReplicatedStorage.Shared.Building.Grid)
local Site = require(ReplicatedStorage.Shared.Building.Site)

local Homes = require(script.Parent.Homes)
local Houses = require(script.Parent.Houses)
local Inventory = require(script.Parent.Parent.Inventory)
local Team = require(script.Parent.Team)

local DebugTools = {}

local FREE_ITEMS: { [string]: number } = {
	Martilyo = 1,
	Kahoy = 300,
	Bato = 120,
	Kogon = 60,
	Pako = 60,
	Yero = 20,
	Brace = 8,
	Kamote = 5,
}
local DAMAGE = 30
local BIG_HOUSES = 40
local PIECES_EACH = 150
-- Studio gives its test players the ids -1, -2 and so on, so these stay far below them.
local FIRST_ID = -1000

local function forOwnPieces(player: Player, visit: (piece: Houses.Piece) -> ())
	local house = Houses.get(Team.houseId(player.UserId))
	if house then
		for _, piece in table.clone(house.pieces) do
			visit(piece)
		end
	end
end

-- Three storeys of 4 x 4 squares, cut off at 150 pieces.
local function addBigHouse(id: number, x: number, y: number, z: number)
	local house = Houses.create(id, { x = x, y = y, z = z, turn = 0 })
	local function add(slot: Grid.Slot)
		if house.count < PIECES_EACH and house.slots[Grid.key(slot)] == nil then
			Houses.add(house, slot, slot.kind == "Floor" and slot.storey == 1)
		end
	end
	for storey = 1, 3 do
		for squareX = 0, 3 do
			for squareZ = 0, 3 do
				add({ kind = "Floor", x = squareX, z = squareZ, storey = storey })
				add({ kind = "Wall", x = squareX, z = squareZ, storey = storey, side = "X" })
				add({ kind = "Window", x = squareX, z = squareZ, storey = storey, side = "Z" })
			end
		end
		for square = 0, 3 do
			add({ kind = "Wall", x = 4, z = square, storey = storey, side = "X" })
			add({ kind = "Wall", x = square, z = 4, storey = storey, side = "Z" })
		end
	end
end

local function addBigHouses(player: Player): string?
	local position = Team.position(player)
	if not RunService:IsStudio() and #Players:GetPlayers() > 1 then
		return "Only when you're alone on the island"
	elseif position == nil or Houses.get(FIRST_ID - 1) then
		return "The big houses are already there"
	end
	local startedAt = os.clock()
	for index = 1, BIG_HOUSES do
		local x = position.X + ((index - 1) % 8 - 3.5) * 48
		local z = position.Z + (math.floor((index - 1) / 8) - 2) * 48 + 30
		local ground = Site.groundAt(x, position.Y, z) or position.Y
		addBigHouse(FIRST_ID - index, x, ground + 4, z)
	end
	local builtAt = os.clock()
	for _, model in Houses.list() do
		local piece = Houses.pieceOf(model)
		if piece then
			Houses.damage(piece, DAMAGE)
		end
	end
	local pieces = #Houses.list()
	print(
		string.format(
			"%d pieces built in %.0f ms and damaged in %.0f ms",
			pieces,
			(builtAt - startedAt) * 1000,
			(os.clock() - builtAt) * 1000
		)
	)
	return `{pieces} pieces on the island`
end

-- Numbers that must stay the same while fake requests come in.
local function printSnapshot(player: Player)
	local health = 0
	local list = Houses.list()
	for _, model in list do
		health += model:GetAttribute("Health") :: number
	end
	local items: { string } = {}
	for item in FREE_ITEMS do
		table.insert(items, `{item} {Inventory.count(player.UserId, item)}`)
	end
	table.sort(items)
	print(`Snapshot: {#list} pieces, {health} health, {table.concat(items, ", ")}`)
end

local function printWhereAmI(player: Player)
	local position = Team.position(player)
	if position then
		local home = Homes.home(Team.houseId(player.UserId))
		print(`Indoors: {Homes.isIndoors(position)}. Your home: {home}`)
	end
end

function DebugTools.run(player: Player, tool: any): string?
	if tool == "Items" then
		for item, amount in FREE_ITEMS do
			Inventory.give(player.UserId, item, amount)
		end
		return "You got free items"
	elseif tool == "Damage" then
		forOwnPieces(player, function(piece)
			Houses.damage(piece, DAMAGE)
		end)
		return `Your house took {DAMAGE} damage`
	elseif tool == "Wet" or tool == "Dry" then
		forOwnPieces(player, function(piece)
			Houses.setWet(piece, tool == "Wet")
		end)
		return `Your house is {string.lower(tool)}`
	elseif tool == "WhereAmI" then
		printWhereAmI(player)
	elseif tool == "Snapshot" then
		printSnapshot(player)
	elseif tool == "OneTeam" then
		if #Houses.list() > 0 then
			return "Press this before anyone builds"
		end
		Team.putEveryoneTogether()
		return "Everyone here is one team now"
	elseif tool == "BigHouses" then
		return addBigHouses(player)
	end
	return nil
end

return DebugTools
