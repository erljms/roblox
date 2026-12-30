--!strict
-- Which class each player plays in this match, also told to their own screens. The test button can change it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bonus = require(ReplicatedStorage.Shared.Classes.Bonus)
local Classes = require(ReplicatedStorage.Shared.Config.Classes)

local Match = require(script.Parent.Parent.Match)

local Chosen = {}

-- User id -> class, only from the test button.
local tests: { [number]: string } = {}

function Chosen.of(userId: number): string
	return tests[userId] or Match.getClassId(userId)
end

local function show(player: Player)
	player:SetAttribute(Bonus.ATTRIBUTE, Chosen.of(player.UserId))
end

-- Only for testing. The caller checks that. Returns the name of the new class.
function Chosen.testNext(userId: number): string
	local current = Chosen.of(userId)
	local nextOne = Classes[1]
	for index, class in Classes do
		if class.id == current then
			nextOne = Classes[index % #Classes + 1]
		end
	end
	tests[userId] = nextOne.id
	local player = Players:GetPlayerByUserId(userId)
	if player then
		show(player)
	end
	return nextOne.name
end

function Chosen.start()
	Match.playerJoined:connect(show)
end

return Chosen
