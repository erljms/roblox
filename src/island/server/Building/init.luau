--!strict
-- The houses players build. This file has the functions other systems use; the work is in the modules inside.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Building)
local Contracts = require(ReplicatedStorage.Shared.Contracts)
local Touching = require(ReplicatedStorage.Shared.Building.Touching)

local Bauls = require(script.Bauls)
local Hammer = require(script.Hammer)
local Homes = require(script.Homes)
local Houses = require(script.Houses)
local Requests = require(script.Requests)
local Team = require(script.Team)

local Building: Contracts.Building = {
	start = function()
		Houses.start()
		Bauls.start()
		Requests.start()
		task.spawn(function()
			while true do
				Houses.update()
				task.wait(Config.updateSeconds)
			end
		end)
	end,

	getPieces = Houses.list,

	-- Every cause does the same to a house. Typhoon decides how much, by material and height.
	damage = function(piece, amount, _cause)
		local found = Houses.pieceOf(piece)
		if found then
			Houses.damage(found, amount)
		end
	end,

	setWet = function(piece, isWet)
		local found = Houses.pieceOf(piece)
		if found then
			Houses.setWet(found, isWet)
		end
	end,

	getTouching = function(piece)
		local touching: { Model } = {}
		local found = Houses.pieceOf(piece)
		local house = found and not found.isLoose and Houses.get(found.houseId)
		if found and house then
			for _, other in house.pieces do
				if other ~= found and Touching.touches(found.slot, other.slot) then
					table.insert(touching, other.model)
				end
			end
		end
		return touching
	end,

	isIndoors = Homes.isIndoors,

	getHome = function(userId)
		return Homes.home(Team.houseId(userId))
	end,

	pieceFell = Houses.pieceFell,
	repairedForOthers = Hammer.repairedForOthers,
}

return Building
