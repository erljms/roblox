--!strict
-- Builds the lobby: flat ground, a pad for each queue, and the private match pad.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local FlatGround = require(ReplicatedStorage.Shared.FlatGround)
local Joining = require(ReplicatedStorage.Shared.Config.Joining)

local GROUND_COLOR = Color3.fromRGB(150, 120, 90)
local OPEN_COLOR = Color3.fromRGB(80, 160, 110)
local CLOSED_COLOR = Color3.fromRGB(110, 110, 110)
local PRIVATE_COLOR = Color3.fromRGB(210, 150, 60)

local PAD_SIZE = Vector3.new(18, 1, 18)
local PAD_SPACING = 28
-- How far the pads are from the spawn.
local PAD_DISTANCE = 45
local SIGN_HEIGHT = 9

export type Pad = {
	part: BasePart,
	setStatus: (text: string) -> (),
}

export type LobbyWorld = {
	-- In the same order as Joining.queues.
	queuePads: { Pad },
	privatePrompt: ProximityPrompt,
}

local function makeLabel(
	text: string,
	height: number,
	position: number,
	parent: Instance
): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, height)
	label.Position = UDim2.fromScale(0, position)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Text = text
	label.Parent = parent
	return label
end

local function makePad(name: string, title: string, status: string, x: number, color: Color3): Pad
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = PAD_SIZE
	part.Position = Vector3.new(x, PAD_SIZE.Y / 2, -PAD_DISTANCE)
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.Parent = Workspace

	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromScale(14, 5)
	sign.StudsOffsetWorldSpace = Vector3.new(0, SIGN_HEIGHT, 0)
	sign.MaxDistance = 250
	sign.Parent = part

	makeLabel(title, 0.6, 0, sign)
	local statusLabel = makeLabel(status, 0.4, 0.6, sign)

	return {
		part = part,
		setStatus = function(text)
			statusLabel.Text = text
		end,
	}
end

local LobbyWorld = {}

function LobbyWorld.build(): LobbyWorld
	FlatGround.build(GROUND_COLOR)

	local padCount = #Joining.queues + 1
	local function padX(index: number): number
		return (index - (padCount + 1) / 2) * PAD_SPACING
	end

	local queuePads = {}
	for index, queue in Joining.queues do
		table.insert(
			queuePads,
			makePad(
				`Queue{queue.size}`,
				`{queue.size} players`,
				if queue.open then `0/{queue.size}` else "Opens later",
				padX(index),
				if queue.open then OPEN_COLOR else CLOSED_COLOR
			)
		)
	end

	local privatePad = makePad(
		"PrivateMatch",
		"Private match",
		"Just you or your team",
		padX(padCount),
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
