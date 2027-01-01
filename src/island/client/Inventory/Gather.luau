--!strict
-- The Kunin button: finds the nearest thing to gather and swings for as long as the button is held. Close to a
-- burning house it throws a balde of water instead, because looking for that in the bag takes too long.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local Gathering = require(Shared:WaitForChild("Resources"):WaitForChild("Gathering"))
local Messages = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))
local SpotShare = require(Shared:WaitForChild("Resources"):WaitForChild("SpotShare"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local Aim = require(script.Parent.Parent:WaitForChild("Building"):WaitForChild("Aim"))
local BagData = require(script.Parent:WaitForChild("BagData"))
local CooldownRing = require(script.Parent:WaitForChild("CooldownRing"))
local HouseFire = require(script.Parent:WaitForChild("HouseFire"))
local NearSpots = require(script.Parent:WaitForChild("NearSpots"))

type Target = {
	-- Nil for the river and for a fire.
	root: BasePart?,
	label: string,
	-- Nil when the player can't gather it now, and `problem` says why.
	seconds: number?,
	problem: string?,
	isFire: boolean?,
}

local Gather = {}

-- F, because doors and the baul use E.
local KEY = Enum.KeyCode.F
local LOOK_SECONDS = 0.2
local WIDTH = 210
local HEIGHT = 66
-- Long enough for the server to tell that the balde is empty now.
local THROW_SECONDS = 1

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

-- What to do about a fire close by.
local function fireTarget(fire: HouseFire.Near): Target
	if BagData.count(HouseFire.FULL) > 0 then
		if fire.isInReach then
			return { label = "Puts out the fire", seconds = THROW_SECONDS, isFire = true }
		end
		return { label = "Fire!", problem = "Face it and get closer", isFire = true }
	elseif BagData.count("Balde") > 0 then
		return { label = "Fire!", problem = "Fill your balde at the river", isFire = true }
	end
	return { label = "Fire!", problem = "Make a balde in your Bag", isFire = true }
end

local function isFacing(spot: BasePart): boolean
	local root = BagData.root()
	if root == nil then
		return false
	end
	local away = spot.Position - root.Position
	local look = root.CFrame.LookVector
	return Gathering.isFacing(away.X, away.Z, look.X, look.Z)
end

local function findTarget(): Target?
	local position = BagData.position()
	if position == nil or isBlocked() then
		return nil
	end
	local fire = HouseFire.near()
	local root = NearSpots.nearest(position)
	if fire and BagData.count(HouseFire.FULL) > 0 then
		-- Someone who turned to a tree wants the tree, unless the water would hit the fire in front of them.
		if fire.isAimedAt or root == nil or not isFacing(root) then
			return fireTarget(fire)
		end
	end
	if root == nil then
		if
			BagData.count("Balde") > 0
			and Gathering.isAtRiver(position.X, position.Y, position.Z)
		then
			return { root = nil, label = "Fill the balde", seconds = Config.river.seconds }
		end
		return if fire then fireTarget(fire) else nil
	end

	local kind = root:GetAttribute(Messages.spotKind) :: string
	local id = root:GetAttribute(Messages.spotId) :: number
	local label = `{Config.items[kind].label}, {string.lower(SpotShare.sizeName(kind, id))}`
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
	elseif current.isFire then
		button.Text = `Throw water{hint}\n{current.label}`
		button.BackgroundColor3 = Ui.colors.main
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
		if current.isFire then
			remote:FireServer("Use", HouseFire.FULL)
			task.wait(current.seconds)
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

-- `blocked` says when another screen needs the room.
function Gather.start(screen: ScreenGui, blocked: () -> boolean)
	isBlocked = blocked
	remote = Remotes.get("BagRequest")

	CooldownRing.start()
	NearSpots.start()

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

	task.spawn(function()
		while true do
			refresh()
			task.wait(LOOK_SECONDS)
		end
	end)
end

return Gather
