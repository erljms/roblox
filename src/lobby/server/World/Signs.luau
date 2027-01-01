--!strict
-- The painted circle of a queue, and the paper sign above it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CourtPlan = require(ReplicatedStorage.Shared.Lobby.CourtPlan)
local Parts = require(script.Parent.Parts)

export type Pad = {
	-- Invisible. Who is inside it stands on the circle.
	part: BasePart,
	setStatus: (text: string) -> (),
}

local Signs = {}

local WOOD, PAPER = Color3.fromRGB(122, 78, 43), Color3.fromRGB(234, 217, 176)
local INK = Color3.fromRGB(62, 40, 23)
local EDGE = Color3.fromRGB(248, 239, 216)

local SIGN_Y = 9.5
-- Width and height of the sign in studs, and its frame as a share of each.
local SIGN = Vector2.new(16, 6.8)
local FRAME = 0.35
-- In pixels. Without this it would fill the screen of who stands on the circle.
local LARGEST = Vector2.new(200, 85)

local function addText(text: string, height: number, y: number, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.92, height)
	label.Position = UDim2.fromScale(0.04, y)
	label.Font = Enum.Font.PatrickHand
	label.TextScaled = true
	label.TextColor3 = INK
	label.Text = text
	label.Parent = parent
	return label
end

local function addBoard(parent: Instance): Frame
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromScale(SIGN.X, SIGN.Y)
	sign.StudsOffsetWorldSpace = Vector3.new(0, SIGN_Y, 0)
	sign.MaxDistance = 250
	sign.LightInfluence = 0
	sign.Parent = parent

	local wood = Instance.new("Frame")
	wood.Size = UDim2.fromScale(1, 1)
	wood.AnchorPoint = Vector2.new(0.5, 0.5)
	wood.Position = UDim2.fromScale(0.5, 0.5)
	wood.BackgroundColor3 = WOOD
	wood.BorderSizePixel = 0
	wood.Parent = sign
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = LARGEST
	limit.Parent = wood
	local paper = Instance.new("Frame")
	paper.Size = UDim2.fromScale(1 - 2 * FRAME / SIGN.X, 1 - 2 * FRAME / SIGN.Y)
	paper.AnchorPoint = Vector2.new(0.5, 0.5)
	paper.Position = UDim2.fromScale(0.5, 0.5)
	paper.BackgroundColor3 = PAPER
	paper.BorderSizePixel = 0
	paper.Parent = wood
	for _, frame in { wood, paper } do
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.06, 0)
		corner.Parent = frame
	end
	return paper
end

function Signs.build(name: string, title: string, status: string, x: number, color: Color3): Pad
	local size = CourtPlan.padSize
	local z = -CourtPlan.padDistance
	Parts.disc(`{name}Edge`, size + 1.4, 0.16, Vector3.new(x, 0.08, z), EDGE, Workspace)
	Parts.disc(`{name}Circle`, size, 0.2, Vector3.new(x, 0.1, z), color, Workspace)

	local part = Parts.make(
		name,
		Vector3.new(size, 1, size),
		CFrame.new(x, 0.5, z),
		color,
		Workspace,
		{ transparency = 1 }
	)
	local paper = addBoard(part)
	addText(title, 0.54, 0.02, paper)
	local statusLabel = addText(status, 0.4, 0.56, paper)
	return {
		part = part,
		setStatus = function(text)
			statusLabel.Text = text
		end,
	}
end

return Signs
