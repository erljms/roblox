--!strict
-- Helping others: getting a knocked-down player up, and using a medkit.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Survival)
local Messages = require(ReplicatedStorage.Shared.Survival.Messages)
local Signal = require(ReplicatedStorage.Shared.Signal)

local Bodies = require(script.Parent.Bodies)
local Classes = require(script.Parent.Parent.Classes)
local Inventory = require(script.Parent.Parent.Inventory)
local Lives = require(script.Parent.Lives)
local People = require(script.Parent.People)

local Helping = {
	-- Fires when someone got a knocked-down player up. Money pays the helper once both brothers have added this to
	-- Contracts.Survival.
	helpedUp = Signal.new() :: Signal.Signal<{ helper: number, helped: number }>,
}

-- The server sees a moving player, and a button, a moment late.
local REACH_SLACK = 4
local TIME_SLACK = 0.5

-- Helper's user id -> when they started holding which prompt.
local holding: { [number]: { prompt: ProximityPrompt, since: number } } = {}

local function distance(first: number, second: number): number
	local from, to = Bodies.root(first), Bodies.root(second)
	return if from and to then (from.Position - to.Position).Magnitude else math.huge
end

local function downPerson(prompt: ProximityPrompt): People.Person?
	if prompt.Name ~= Messages.helpPrompt then
		return nil
	end
	local character = prompt:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	local person = player and People.get(player.UserId)
	return if person and person.run.state == "Down" then person else nil
end

local function onHelped(prompt: ProximityPrompt, helper: Player)
	local person, by = downPerson(prompt), People.get(helper.UserId)
	local hold = holding[helper.UserId]
	holding[helper.UserId] = nil
	if person == nil or by == nil or person == by or by.run.state ~= "Alive" then
		return
	elseif hold == nil or hold.prompt ~= prompt then
		return
	elseif Workspace:GetServerTimeNow() - hold.since < Config.helping.seconds - TIME_SLACK then
		return
	elseif distance(helper.UserId, person.userId) > Config.helping.reach + REACH_SLACK then
		return
	end
	Lives.helpUp(person, Classes.getBonus(helper.UserId, "HealAmount"))
	Helping.helpedUp:fire({ helper = helper.UserId, helped = person.userId })
end

-- Heals whoever nearby has the least health. The user comes first when it's equal. Returns what to tell the user.
function Helping.useMedkit(user: People.Person): string
	local worst = user
	for userId, person in People.all() do
		if
			person.isHere
			and person.run.state == "Alive"
			and person.vitals.health < worst.vitals.health
			and distance(user.userId, userId) <= Config.medkit.reach
		then
			worst = person
		end
	end
	if worst.vitals.health >= 100 then
		-- Using it already took it from the bag.
		Inventory.give(user.userId, "Medkit", 1)
		return "Nobody here is hurt"
	end
	Lives.heal(worst, Config.medkit.health * Classes.getBonus(user.userId, "HealAmount"))
	local player = Players:GetPlayerByUserId(worst.userId)
	return if worst == user or player == nil
		then "You used a medkit"
		else `You healed {player.DisplayName}`
end

function Helping.start()
	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, helper)
		if prompt.Name == Messages.helpPrompt then
			holding[helper.UserId] = { prompt = prompt, since = Workspace:GetServerTimeNow() }
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(onHelped)
	Players.PlayerRemoving:Connect(function(player)
		holding[player.UserId] = nil
	end)
end

return Helping
