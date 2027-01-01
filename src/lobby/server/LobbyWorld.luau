--!strict
-- Builds the lobby: a covered court that is used as an evacuation center, with a circle for each queue and one for a
-- private match.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Joining = require(ReplicatedStorage.Shared.Config.Joining)
local CourtPlan = require(ReplicatedStorage.Shared.Lobby.CourtPlan)
local World = script.Parent.World
local Camp = require(World.Camp)
local Court = require(World.Court)
local Outside = require(World.Outside)
local Signs = require(World.Signs)

local OPEN_COLOR = Color3.fromRGB(79, 122, 58)
local CLOSED_COLOR = Color3.fromRGB(124, 116, 104)
local PRIVATE_COLOR = Color3.fromRGB(200, 126, 42)

export type Pad = Signs.Pad

export type LobbyWorld = {
	-- In the same order as Joining.queues.
	queuePads: { Pad },
	privatePrompt: ProximityPrompt,
}

local LobbyWorld = {}

function LobbyWorld.build(): LobbyWorld
	-- Studio's Baseplate template comes with its own floor and spawn, which would overlap ours.
	for _, child in Workspace:GetChildren() do
		if child.Name == "Baseplate" or child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end
	Court.build()
	Camp.build()
	Outside.build()

	local padCount = #Joining.queues + 1
	local queuePads = {}
	for index, queue in Joining.queues do
		table.insert(
			queuePads,
			Signs.build(
				`Queue{queue.size}`,
				`{queue.size} players`,
				if queue.open then `0/{queue.size}` else "Opens later",
				CourtPlan.padX(index, padCount),
				if queue.open then OPEN_COLOR else CLOSED_COLOR
			)
		)
	end

	local privatePad = Signs.build(
		"PrivateMatch",
		"Private match",
		"Just you or your team",
		CourtPlan.padX(padCount, padCount),
		PRIVATE_COLOR
	)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Start now"
	prompt.ObjectText = "Private match"
	-- Holding it keeps players from starting a match by accident.
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = privatePad.part

	return { queuePads = queuePads, privatePrompt = prompt }
end

return LobbyWorld
