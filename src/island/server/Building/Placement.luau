--!strict
-- Puts new pieces in the world for a player, if every rule allows it. Nothing in here waits, so two teammates
-- who place at the same moment are handled one after the other.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Building)
local Costs = require(ReplicatedStorage.Shared.Building.Costs)
local Grid = require(ReplicatedStorage.Shared.Building.Grid)
local Rooms = require(ReplicatedStorage.Shared.Building.Rooms)
local Site = require(ReplicatedStorage.Shared.Building.Site)

local Classes = require(script.Parent.Parent.Classes)
local Bauls = require(script.Parent.Bauls)
local Doors = require(script.Parent.Doors)
local Houses = require(script.Parent.Houses)
local Payment = require(script.Parent.Payment)
local Team = require(script.Parent.Team)

local Placement = {}

local TOO_FAR = "Too far away"

-- True when the new piece would leave someone from another team without a way out. They can always open a
-- door from inside, so a house with a door is fine.
local function trapsSomeone(id: number, house: Site.HouseState, slot: Grid.Slot): boolean
	local cells: { string } = {}
	for _, position in Team.strangers(id) do
		local x, z, storey = Grid.cellAt(house.place, position.X, position.Y, position.Z)
		if math.abs(x) <= Config.maxSquares and math.abs(z) <= Config.maxSquares then
			table.insert(cells, Rooms.cellKey(x, z, storey))
		end
	end
	if #cells == 0 then
		return false
	end
	local after = table.clone(house.slots)
	after[Grid.key(slot)] = slot
	local enclosed = Rooms.enclosed(after, true)
	for _, cell in cells do
		if enclosed[cell] then
			return true
		end
	end
	return false
end

-- Returns what to tell the player, or nil when it worked.
local function place(
	player: Player,
	state: Site.HouseState,
	slot: Grid.Slot,
	house: Houses.House?
): string?
	local userId = player.UserId
	local id = Team.houseId(userId)
	local at = Grid.toWorld(state.place, slot)
	if not Team.isNear(player, Vector3.new(at.x, at.y, at.z), Config.reach) then
		return TOO_FAR
	end

	local limit = Config.piecesPerPlayer * Team.size(userId)
	if house and house.count >= limit then
		return `Your team has reached its limit of {limit} pieces`
	end
	if slot.kind == "Baul" and #Houses.baulsOf(id) >= Team.size(userId) then
		return "Your team can have 1 baul per player"
	end

	local answer = Site.check(state, slot, house and house.folder)
	if answer.problem then
		return answer.problem
	end
	if trapsSomeone(id, state, slot) then
		return "Someone would be trapped inside. Add a door first"
	end

	local cost = Costs.toBuild(slot.kind, Classes.getBonus(userId, "BuildCost"))
	local problem = Payment.take(userId, cost)
	if problem then
		return problem
	end
	local target = house or Houses.create(id, state.place)
	local piece = Houses.add(target, slot, answer.isOnGround, answer.length)
	if slot.kind == "Door" then
		Doors.setUp(piece)
	elseif slot.kind == "Baul" then
		Bauls.setUp(piece)
	end
	return nil
end

function Placement.add(player: Player, slot: Grid.Slot): string?
	local house = Houses.get(Team.houseId(player.UserId))
	if house == nil then
		return "Start with a floor or a post"
	end
	return place(player, house, slot, house)
end

local function isNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < 10000
end

-- The first piece of a house. The server works out the height itself, from the real ground.
function Placement.start(player: Player, request: any): string?
	if type(request) ~= "table" then
		return nil
	end
	local kind, x, z, lift, turn = request.kind, request.x, request.z, request.lift, request.turn
	if kind ~= "Floor" and kind ~= "Post" then
		return nil
	end
	if not (isNumber(x) and isNumber(z) and isNumber(turn)) or turn % Config.turnStep ~= 0 then
		return nil
	end
	-- A floor starts on the ground. A post needs some room under the house.
	if table.find(Config.lifts, lift) == nil or (kind == "Floor") ~= (lift == 0) then
		return nil
	end

	if Houses.get(Team.houseId(player.UserId)) then
		return "Your team already has a house. Take it down first to move"
	end
	local from = Team.position(player)
	if from == nil then
		return nil
	end
	-- Checked here too, before searching for the ground somewhere far away.
	if (Vector3.new(x, from.Y, z) - from).Magnitude > Config.reach + Config.reachSlack then
		return TOO_FAR
	end
	local housePlace, slot = Site.firstPlace(kind, x, from.Y, z, lift, turn % 360)
	if housePlace == nil or slot == nil then
		return "You can't build here"
	end
	return place(player, { place = housePlace, slots = {}, claimed = {}, onGround = {} }, slot, nil)
end

return Placement
