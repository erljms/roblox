--!strict
-- Trees near the camera lean and swing in strong wind. They only move on this player's screen: the trunk that players
-- bump into, and everything the server knows about a tree, stay where they are.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Scenery"))
local GraphicsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Graphics"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local Messages = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))
local SpotShare = require(Shared:WaitForChild("Resources"):WaitForChild("SpotShare"))
local TreeSway = require(Shared:WaitForChild("Island"):WaitForChild("TreeSway"))
local BlownLeaves = require(script.Parent:WaitForChild("BlownLeaves"))
local TornTrees = require(script.Parent:WaitForChild("TornTrees"))

type Piece = {
	part: BasePart,
	isLeaves: boolean,
	-- Where it is without wind, and where this script last put it.
	rest: CFrame,
	put: CFrame,
}
type Near = { root: BasePart, distance: number }
type Tree = {
	foot: Vector3,
	pieces: { Piece },
	isWanted: boolean,
	-- Goes from 0 to 1 when a tree starts, and back when it stops, so it never jumps.
	share: number,
}

local rule = Config.treeSway
local isPhone = DeviceSpeed.isPhone()
local most = if isPhone then rule.phoneMost else rule.most
local reach = if isPhone then rule.phoneDistance else rule.distance

-- The bottom of every tree that has streamed in.
local feet: { [BasePart]: Vector3 } = {}
local swaying: { [BasePart]: Tree } = {}

local function pieceOf(part: BasePart): Piece
	return {
		part = part,
		isLeaves = part.Material == Enum.Material.Grass,
		rest = part.CFrame,
		put = part.CFrame,
	}
end

local function piecesOf(root: BasePart): { Piece }
	local pieces: { Piece } = {}
	-- Only the tree itself. Its roots are next to it, and stay in the ground.
	local plant = root:FindFirstChild("Plant")
	if plant and plant:IsA("BasePart") then
		table.insert(pieces, pieceOf(plant))
	elseif plant then
		for _, part in plant:GetDescendants() do
			if part:IsA("BasePart") then
				table.insert(pieces, pieceOf(part))
			end
		end
	end
	return pieces
end

-- Trees that someone is chopping stand still, or their notch would move away from the axe. So do stumps.
local function isWhole(root: BasePart): boolean
	local id = root:GetAttribute(Messages.spotId)
	local left = root:GetAttribute(Messages.spotLeft)
	return type(id) == "number" and type(left) == "number" and left >= SpotShare.pieces("Kahoy", id)
end

-- Parts that a tree gets while it sways. They start where they are without wind.
local function addPieces(tree: Tree, parts: { BasePart })
	for _, part in parts do
		table.insert(tree.pieces, pieceOf(part))
	end
end

-- Some of the trees that sway lose a branch.
local function breakBranches(force: number, seconds: number)
	if force < Config.stormTrees.breakForce or Graphics.isLow() then
		return
	end
	for root, tree in swaying do
		if tree.isWanted and isWhole(root) then
			addPieces(tree, TornTrees.maybeBreak(root, seconds))
		end
	end
end

-- The foot of a tree that sways, for leaves to come from.
local function anyTree(): Vector3?
	local list: { Vector3 } = {}
	for _, tree in swaying do
		if tree.isWanted then
			table.insert(list, tree.foot)
		end
	end
	return if #list > 0 then list[math.random(#list)] else nil
end

local function pick(position: Vector3, isWindy: boolean)
	for _, tree in swaying do
		tree.isWanted = false
	end
	if not isWindy or GuiService.ReducedMotionEnabled then
		return
	end
	local amount = math.ceil(most * Graphics.share(GraphicsConfig.low.sway))
	local near: { Near } = {}
	for root, foot in feet do
		local distance = (foot - position).Magnitude
		if distance < reach and isWhole(root) then
			table.insert(near, { root = root, distance = distance })
		end
	end
	if #near > amount then
		table.sort(near, function(a: Near, b: Near)
			return a.distance < b.distance
		end)
	end
	for index = 1, math.min(#near, amount) do
		local root = near[index].root
		local tree = swaying[root]
		if tree then
			tree.isWanted = true
		else
			local pieces = piecesOf(root)
			if #pieces > 0 then
				swaying[root] = { foot = feet[root], pieces = pieces, isWanted = true, share = 0 }
				-- One that lost a branch before still misses it when it loads again.
				addPieces(swaying[root], TornTrees.again(root))
			end
		end
	end
end

local beat = 0

local function sway(delta: number)
	local wind = Workspace.GlobalWind
	local force = TreeSway.force(wind.Magnitude)
	beat += delta * (rule.speed + rule.speedInStorm * force)
	if next(swaying) == nil then
		return
	end
	-- Leaning is a turn around the line across the wind.
	local axis = Vector3.yAxis:Cross(wind)
	axis = if axis.Magnitude > 0.1 then axis.Unit else Vector3.xAxis

	local parts: { BasePart } = {}
	local places: { CFrame } = {}
	for root, tree in swaying do
		local goal = if tree.isWanted then 1 else 0
		local step = delta / rule.easeSeconds
		tree.share += math.clamp(goal - tree.share, -step, step)
		local foot = tree.foot
		local lean = TreeSway.lean(force, beat, foot.X, foot.Z) * tree.share
		local rustle = TreeSway.rustle(force, beat, foot.X, foot.Z) * tree.share
		local around = CFrame.new(foot)
		local back = CFrame.new(-foot)
		local woodTurn = around * CFrame.fromAxisAngle(axis, lean) * back
		local leafTurn = around * CFrame.fromAxisAngle(axis, lean + rustle) * back
		for index = #tree.pieces, 1, -1 do
			local piece = tree.pieces[index]
			if not piece.part:IsDescendantOf(root) then
				-- Chopping gives a tree another model. That one starts in its place.
				table.remove(tree.pieces, index)
				continue
			end
			local current = piece.part.CFrame
			if not current:FuzzyEq(piece.put, 1e-3) then
				-- Something else moved it, so that is its place from now on.
				piece.rest = current
			end
			piece.put = if tree.share == 0
				then piece.rest
				else (if piece.isLeaves then leafTurn else woodTurn) * piece.rest
			table.insert(parts, piece.part)
			table.insert(places, piece.put)
		end
		if #tree.pieces == 0 or (tree.share == 0 and not tree.isWanted) then
			swaying[root] = nil
		end
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

local function follow(instance: Instance)
	if instance:IsA("BasePart") and instance:GetAttribute(Messages.spotKind) == "Kahoy" then
		feet[instance] = instance.Position - Vector3.yAxis * instance.Size.Y / 2
	end
end

CollectionService:GetInstanceAddedSignal(Messages.spotTag):Connect(follow)
CollectionService:GetInstanceRemovedSignal(Messages.spotTag):Connect(function(instance)
	local root = instance :: BasePart
	feet[root] = nil
	swaying[root] = nil
end)
for _, instance in CollectionService:GetTagged(Messages.spotTag) do
	follow(instance)
end

local sinceSway = 0
RunService.Heartbeat:Connect(function(delta)
	sinceSway += delta
	if sinceSway >= Config.sway.updateSeconds then
		sway(sinceSway)
		sinceSway = 0
	end
end)

BlownLeaves.start(anyTree)
while true do
	local camera = Workspace.CurrentCamera
	if camera then
		local force = TreeSway.force(Workspace.GlobalWind.Magnitude)
		pick(camera.CFrame.Position, force > 0)
		breakBranches(force, rule.pickSeconds)
		TornTrees.heal(camera, force > 0)
	end
	task.wait(rule.pickSeconds)
end
