--!strict
-- Picking the island's one rare carnation. Whoever is first gets it, once per match.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carnation = require(ReplicatedStorage.Shared.Island.Carnation)
local Config = require(ReplicatedStorage.Shared.Config.Resources)
local Messages = require(ReplicatedStorage.Shared.Resources.Messages)

local Bags = require(script.Parent.Bags)
local Match = require(script.Parent.Parent.Match)
local Requests = require(script.Parent.Requests)
local Swings = require(script.Parent.Swings)
local Where = require(script.Parent.Where)

local RareFind = {}

local rule = Config.carnation
-- Who found the carnation in this match.
local finder: number? = nil

-- The place for the reward. The brother wants an achievement that each player can claim once, ever, and that pays
-- saved lobby money. Money is Phase 7 and both brothers have to agree on it first, so nothing is paid yet.
local function onFound(_userId: number) end

-- The one part that shakes and loses petals.
local function partOf(flower: Instance): BasePart?
	return if flower:IsA("BasePart") then flower else flower:FindFirstChildWhichIsA("BasePart")
end

local function pick(player: Player, flower: PVInstance, prompt: ProximityPrompt)
	local userId = player.UserId
	local position = Where.position(player)
	-- Roblox trusts the client about where it is, so the distance is checked again.
	if
		not prompt.Enabled
		or position == nil
		or not Match.canAct(userId)
		or (flower:GetPivot().Position - position).Magnitude > rule.reach + Config.reachSlack
	then
		return
	end
	prompt.Enabled = false
	Bags.give(userId, rule.item, 1)
	Swings.send(player, "Pick", partOf(flower))
	Requests.notify(player, "You found the rare carnation!")
	-- Only the test button in Studio can grow a second one, and that one doesn't count.
	if finder == nil then
		finder = userId
		onFound(userId)
	end
	-- It shakes and loses petals first.
	task.delay(Config.swing.hitSeconds + Config.swing.shake.seconds, function()
		flower:Destroy()
	end)
end

local function prepare(instance: Instance)
	local flower = instance :: PVInstance
	local part = partOf(flower)
	if part == nil then
		return
	end
	part:SetAttribute(Messages.spotKind, rule.item)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PickCarnation"
	prompt.ObjectText = "Rare carnation"
	prompt.ActionText = "Kunin"
	-- The same key as for everything else players gather.
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.HoldDuration = rule.holdSeconds
	prompt.MaxActivationDistance = rule.reach
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		pick(player, flower, prompt)
	end)
	prompt.Parent = part
end

function RareFind.start()
	CollectionService:GetInstanceAddedSignal(Carnation.tag):Connect(prepare)
	for _, flower in CollectionService:GetTagged(Carnation.tag) do
		prepare(flower)
	end
end

return RareFind
