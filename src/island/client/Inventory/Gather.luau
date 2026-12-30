--!strict
-- The Kunin button: finds the nearest thing to gather and swings for as long as the button is held.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local Gathering = require(Shared:WaitForChild("Resources"):WaitForChild("Gathering"))
local SeaCreatures = require(Shared:WaitForChild("Island"):WaitForChild("SeaCreatures"))
local Messages = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))
local SpotShare = require(Shared:WaitForChild("Resources"):WaitForChild("SpotShare"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local Aim = require(script.Parent.Parent:WaitForChild("Building"):WaitForChild("Aim"))
local BagData = require(script.Parent:WaitForChild("BagData"))
local CooldownRing = require(script.Parent:WaitForChild("CooldownRing"))

type Target = {
	-- Nil for the river.
	root: BasePart?,
	label: string,
	-- Nil when the player can't gather it now, and `problem` says why.
	seconds: number?,
	problem: string?,
}

local Gather = {}

-- F, because doors and the baul use E.
local KEY = Enum.KeyCode.F
local LOOK_SECONDS = 0.2
local WIDTH = 210
local HEIGHT = 66

-- Larger than every reach, so only the squares around the player have to be searched.
local CELL = 16

-- Everything that can be gathered that has streamed in, by the square it stands in.
local cells: { [Vector3]: { [BasePart]: { position: Vector3, reach: number } } } = {}
local cellOfRoot: { [BasePart]: Vector3 } = {}
local target: Target?
local isHolding = false
local isSwinging = false
local isBlocked: () -> boolean

local button: TextButton
local highlight: Highlight
-- What the outline is around, and what tells when its model changes.
local outlined: BasePart?
local changes: RBXScriptConnection?
-- The wait until the next hit.
local waitFrom = 0
local waitSeconds = 0
-- What the last hit used up. The server's answer that nothing is left takes a moment.
local emptied: BasePart?
local remote: RemoteEvent

local function cellOf(position: Vector3): Vector3
	return Vector3.new(math.floor(position.X / CELL), 0, math.floor(position.Z / CELL))
end

local function nearest(position: Vector3): BasePart?
	local best: BasePart?
	local bestDistance = math.huge
	local middle = cellOf(position)
	for x = -1, 1 do
		for z = -1, 1 do
			for root, near in cells[middle + Vector3.new(x, 0, z)] or {} do
				local distance = (near.position - position).Magnitude
				if
					distance <= near.reach
					and distance < bestDistance
					and root:GetAttribute(Messages.spotLeft) ~= 0
				then
					best = root
					bestDistance = distance
				end
			end
		end
	end
	return best
end

local function findTarget(): Target?
	local position = BagData.position()
	if position == nil or isBlocked() then
		return nil
	end
	local root = nearest(position)
	if root == nil then
		if
			BagData.count("Balde") > 0
			and Gathering.isAtRiver(position.X, position.Y, position.Z)
		then
			return { root = nil, label = "Fill the balde", seconds = Config.river.seconds }
		end
		return nil
	end

	local kind = root:GetAttribute(Messages.spotKind) :: string
	local id = root:GetAttribute(Messages.spotId) :: number
	-- Fish have names of their own.
	local creature = SeaCreatures.kinds[root:GetAttribute(Messages.spotLook) :: string]
	local name = if creature then creature.label else Config.items[kind].label
	local label = `{name}, {string.lower(SpotShare.sizeName(kind, id))}`
	local swing = Gathering.swingFor(kind, BagData.count)
	if swing == nil then
		return { root = root, label = label, problem = Config.spots[kind].needs }
	elseif BagData.get().space < 1 then
		return { root = root, label = label, problem = "Your bag is full" }
	end
	return { root = root, label = label, seconds = swing.seconds }
end

-- A hit puts another model in its place, and the outline has to follow it at once.
local function outline(root: BasePart?)
	local plant = root and root:FindFirstChild("Plant")
	highlight.Adornee = plant
	highlight.Enabled = plant ~= nil
end

-- Shows the wait only above something that can be hit next, so not above a tree that was just used up.
local function updateRing()
	if os.clock() >= waitFrom + waitSeconds then
		return
	end
	local current = target
	local above: BasePart?
	if current and current.seconds and (current.root == nil or current.root ~= emptied) then
		-- Above the player's own head when there is nothing to hit, like at the river.
		above = current.root or BagData.root()
	end
	if above then
		CooldownRing.show(above, waitFrom, waitSeconds)
	else
		CooldownRing.hide()
	end
end

local function refresh()
	target = findTarget()
	updateRing()
	local current = target
	button.Visible = current ~= nil
	local root = current and current.root
	if root ~= outlined then
		outlined = root
		if changes then
			changes:Disconnect()
		end
		changes = root and root.ChildAdded:Connect(function()
			outline(root)
		end)
	end
	outline(root)
	if current == nil then
		return
	end

	local hint = if Aim.usesTouch() then "" else " (F)"
	if current.problem then
		button.Text = `{current.label}\n{current.problem}`
		button.BackgroundColor3 = Ui.colors.quiet
	elseif root then
		local left = root:GetAttribute(Messages.spotLeft)
		button.Text = `Kunin{hint}\n{current.label}: {left} left`
		button.BackgroundColor3 = Ui.colors.main
	else
		button.Text = `Kunin{hint}\n{current.label}`
		button.BackgroundColor3 = Ui.colors.main
	end
end

local function swing()
	if isSwinging then
		return
	end
	isSwinging = true
	while isHolding do
		refresh()
		local current = target
		if current == nil or current.seconds == nil then
			-- Keeps holding, so walking to the next tree goes on by itself.
			task.wait(LOOK_SECONDS)
			continue
		end
		local root = current.root
		emptied = nil
		if root then
			if root:GetAttribute(Messages.spotLeft) == 1 then
				emptied = root
			end
			remote:FireServer("Gather", root:GetAttribute(Messages.spotId))
		else
			remote:FireServer("Fill")
		end
		waitFrom, waitSeconds = os.clock(), current.seconds
		updateRing()
		task.wait(current.seconds)
	end
	isSwinging = false
end

local function hold()
	if not isHolding then
		isHolding = true
		task.spawn(swing)
	end
end

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function follow(instance: Instance)
	local kind = instance:GetAttribute(Messages.spotKind)
	local rule = if type(kind) == "string" then Config.spots[kind] else nil
	if rule and instance:IsA("BasePart") then
		-- The bottom of the part, like the server measures it. A spot never moves.
		local position = instance.Position - Vector3.yAxis * instance.Size.Y / 2
		local cell = cellOf(position)
		cells[cell] = cells[cell] or {}
		cells[cell][instance] = { position = position, reach = rule.reach }
		cellOfRoot[instance] = cell
	end
end

local function forget(instance: Instance)
	local root = instance :: BasePart
	local cell = cellOfRoot[root]
	if cell then
		cellOfRoot[root] = nil
		cells[cell][root] = nil
		if next(cells[cell]) == nil then
			cells[cell] = nil
		end
	end
end

-- `blocked` says when another screen needs the room.
function Gather.start(screen: ScreenGui, blocked: () -> boolean)
	isBlocked = blocked
	remote = Remotes.get("BagRequest")

	CooldownRing.start()

	button = Ui.button("", Ui.colors.main, 1, screen, function() end)
	button.Name = "Kunin"
	button.Size = UDim2.fromOffset(WIDTH, HEIGHT)
	local function place()
		if Aim.usesTouch() then
			-- Above the jump button.
			button.AnchorPoint = Vector2.new(1, 1)
			button.Position = UDim2.new(1, -16, 1, -190)
		else
			Ui.placeAboveDock(button, false, 0)
		end
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()
	button.TextSize = 18
	button.Visible = false
	Ui.scale(button)

	highlight = Instance.new("Highlight")
	highlight.FillTransparency = 1
	-- The ground covers it, or the outline would also show what is under the grass.
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.OutlineColor = Color3.fromRGB(255, 244, 200)
	highlight.Enabled = false
	highlight.Parent = Workspace

	local pressing: InputObject?
	button.InputBegan:Connect(function(input)
		if isPress(input) then
			pressing = input
			hold()
		end
	end)
	-- Anywhere on the screen, because a finger may slide off the button. Another finger doesn't count.
	UserInputService.InputEnded:Connect(function(input)
		if input == pressing or input.KeyCode == KEY then
			pressing = nil
			isHolding = false
		end
	end)
	UserInputService.InputBegan:Connect(function(input, wasUsed)
		if not wasUsed and input.KeyCode == KEY then
			hold()
		end
	end)
	-- Nothing tells us about a key that is let go in another window.
	UserInputService.WindowFocusReleased:Connect(function()
		isHolding = false
	end)

	CollectionService:GetInstanceAddedSignal(Messages.spotTag):Connect(follow)
	CollectionService:GetInstanceRemovedSignal(Messages.spotTag):Connect(forget)
	for _, instance in CollectionService:GetTagged(Messages.spotTag) do
		follow(instance)
	end

	task.spawn(function()
		while true do
			refresh()
			task.wait(LOOK_SECONDS)
		end
	end)
end

return Gather
