--!strict
-- What the weather does to campfires: floods put them out at once, and rain does it when they have no roof.
-- Otherwise a siga outside would keep people warm through a weak typhoon, and nobody would need a house.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Typhoon)

local Clock = require(script.Parent.Clock)
local Cover = require(script.Parent.Cover)
local Inventory = require(script.Parent.Parent.Inventory)
local Island = require(script.Parent.Parent.Island)
local Match = require(script.Parent.Parent.Match)
local Notices = require(script.Parent.Notices)

local Sigas = {}

-- People this close are told why it went out. Far enough for someone in the cave whom the water carries off first.
local TELL_DISTANCE = 40

-- How long the rain has been falling on each fire. Forgets fires that are gone.
local rainedOn: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function tellNearby(at: Vector3, text: string)
	for _, player in Match.getPlayers() do
		local character = player.Character
		if character and (character:GetPivot().Position - at).Magnitude <= TELL_DISTANCE then
			Notices.send(player, text)
		end
	end
end

-- `waterDepth` tells how deep a place is under the flood.
function Sigas.update(seconds: number, waterDepth: (position: Vector3) -> number)
	local isFlood, isRaining = Clock.flood() ~= nil, Clock.typhoon() ~= nil
	if not isFlood and not isRaining then
		return
	end
	for _, fire in Inventory.getFires() do
		local at = fire:GetPivot().Position
		if waterDepth(at) > 0 then
			fire:Destroy()
			tellNearby(at, "The water put out the siga.")
		elseif isRaining and not Island.isInCave(at) and not Cover.hasRoof(at) then
			local wet = (rainedOn[fire] or 0) + seconds
			rainedOn[fire] = wet
			if wet >= Config.sigaRainSeconds then
				fire:Destroy()
				tellNearby(at, "The rain put out the siga. It needs a roof.")
			end
		end
	end
end

return Sigas
