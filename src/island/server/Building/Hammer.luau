--!strict
-- What the martilyo does: repairing, upgrading, bracing and taking down. The caller has already checked that the
-- piece is close enough, and belongs to the player's team. Only repairing works on every house.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Building)
local Brace = require(ReplicatedStorage.Shared.Building.Brace)
local Costs = require(ReplicatedStorage.Shared.Building.Costs)
local Signal = require(ReplicatedStorage.Shared.Signal)

local Classes = require(script.Parent.Parent.Classes)
local Houses = require(script.Parent.Houses)
local Inventory = require(script.Parent.Parent.Inventory)
local Payment = require(script.Parent.Payment)
local Team = require(script.Parent.Team)

type Piece = Houses.Piece

local Hammer = {
	-- Fires with the user id of who finished the repair of a part of another team's house. Money pays for it once
	-- both brothers have added this to Contracts.Building.
	helped = Signal.new() :: Signal.Signal<number>,
}

-- The client asks a bit early, so that holding the button stays smooth.
local EARLY = 0.1

-- User id -> when they can hit again.
local nextHit: { [number]: number } = {}

function Hammer.hasOne(userId: number): boolean
	return Inventory.count(userId, Config.hammer) > 0
end

function Hammer.repair(player: Player, piece: Piece): string?
	local userId = player.UserId
	local now = os.clock()
	if now < (nextHit[userId] or 0) - EARLY then
		return nil
	end
	if piece.share >= 1 then
		return "Already at full health"
	end
	local problem = Payment.take(userId, Costs.toRepair(piece.material))
	if problem then
		return problem
	end
	nextHit[userId] = now + Config.repairSeconds * Classes.getBonus(userId, "RepairSpeed")
	Houses.repair(piece)
	if piece.share >= 1 and piece.houseId ~= Team.houseId(userId) then
		Hammer.helped:fire(userId)
	end
	return nil
end

function Hammer.upgrade(player: Player, piece: Piece): string?
	local userId = player.UserId
	local upgrade = Config.materials[piece.material].upgrade
	local cost = Costs.toUpgrade(piece.material, Classes.getBonus(userId, "BuildCost"))
	if upgrade == nil or cost == nil then
		return "This can't get any stronger"
	end
	local problem = Payment.take(userId, cost)
	if problem then
		return problem
	end
	Houses.setMaterial(piece, upgrade.next)
	return nil
end

function Hammer.brace(player: Player, piece: Piece): string?
	local problem = Brace.problem(piece.material, piece.isBraced)
		or Payment.take(player.UserId, Costs.toBrace())
	if problem then
		return problem
	end
	Houses.brace(piece)
	return nil
end

-- Gives back part of the cost. What doesn't fit in the bag goes into the team's bauls, and the rest is lost.
function Hammer.takeDown(player: Player, piece: Piece): string?
	local storage = piece.storage
	if storage and storage:space() < Config.baulLimit then
		return "Empty the baul first"
	end
	local refund = Costs.refund(piece.slot.kind, piece.material, piece.share, piece.isBraced)
	Houses.remove(piece)
	for item, amount in refund do
		local left = amount - Inventory.give(player.UserId, item, amount)
		for _, baul in Houses.baulsOf(piece.houseId) do
			if left > 0 and baul.storage then
				left -= baul.storage:put(item, left)
			end
		end
	end
	return nil
end

function Hammer.forget(userId: number)
	nextHit[userId] = nil
end

return Hammer
