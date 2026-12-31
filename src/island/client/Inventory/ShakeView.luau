--!strict
-- Makes trees, rocks and plants shake when a tool or hand hits them. Only on this player's screen: what players
-- bump into, and everything the server knows, stay where they are.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local Messages = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))
local ShakePose = require(Shared:WaitForChild("Resources"):WaitForChild("ShakePose"))

-- Where a part is at rest, and where this script last put it.
type Piece = { rest: CFrame, put: CFrame }
type Shake = {
	startedAt: number,
	degrees: number,
	foot: Vector3,
	-- It leans around this line, away from the player and back.
	axis: Vector3,
	pieces: { [BasePart]: Piece },
}

local ShakeView = {}

local shakes: { [BasePart]: Shake } = {}

-- What to move. The server puts other models there while something is chopped, so this looks again every frame.
local function partsOf(target: BasePart): { BasePart }
	if target.Transparency < 1 then
		-- The carnation has no invisible part around it.
		return { target }
	end
	local plant = target:FindFirstChild("Plant")
	local parts: { BasePart } = {}
	-- A whole tree may be swaying in the wind, which moves the same parts. That stops at the first hit, when the
	-- server gives the tree a trunk of its own. A stump has none, and doesn't shake.
	local isTree = target:GetAttribute(Messages.spotKind) == "Kahoy"
	if plant == nil or (isTree and plant:FindFirstChild("Trunk") == nil) then
		return parts
	end
	if plant:IsA("BasePart") then
		table.insert(parts, plant)
	end
	for _, part in plant:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
		end
	end
	return parts
end

local function update(target: BasePart, shake: Shake, now: number)
	local lean = ShakePose.lean(now - shake.startedAt)
	local around = CFrame.new(shake.foot)
	local turn = around
		* CFrame.fromAxisAngle(shake.axis, math.rad(shake.degrees) * (lean or 0))
		* around:Inverse()
	for _, part in partsOf(target) do
		local piece = shake.pieces[part]
		if piece == nil then
			piece = { rest = part.CFrame, put = part.CFrame }
			shake.pieces[part] = piece
		elseif not part.CFrame:FuzzyEq(piece.put, 1e-3) then
			-- Something else moved it, so that is its place from now on.
			piece.rest = part.CFrame
		end
		piece.put = if lean then turn * piece.rest else piece.rest
		part.CFrame = piece.put
	end
	if lean == nil then
		shakes[target] = nil
	end
end

-- `target` is the invisible part around a tree, rock or plant, and `from` is where the player stands.
function ShakeView.hit(target: BasePart, from: Vector3)
	local degrees = Config.swing.shake.degrees[target:GetAttribute(Messages.spotKind) :: string]
	if degrees == nil or GuiService.ReducedMotionEnabled then
		return
	end
	local away = (target.Position - from) * Vector3.new(1, 0, 1)
	local running = shakes[target]
	shakes[target] = {
		startedAt = os.clock(),
		degrees = degrees,
		foot = target.Position - Vector3.yAxis * target.Size.Y / 2,
		axis = Vector3.yAxis:Cross(if away.Magnitude > 0.1 then away.Unit else Vector3.zAxis),
		-- A second hit goes on from the same places, or the tree would stay a little crooked.
		pieces = if running then running.pieces else {},
	}
end

function ShakeView.start()
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for target, shake in shakes do
			if target:IsDescendantOf(Workspace) then
				update(target, shake, now)
			else
				shakes[target] = nil
			end
		end
	end)
end

return ShakeView
