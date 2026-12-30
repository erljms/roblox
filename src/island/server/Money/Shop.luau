--!strict
-- The merchant's store: the prompt at the camp, and buying. A client only says which good it wants.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Money)
local Messages = require(ReplicatedStorage.Shared.Money.Messages)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Resources = require(ReplicatedStorage.Shared.Config.Resources)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Store = require(ReplicatedStorage.Shared.Money.Store)

local Accounts = require(script.Parent.Accounts)
local Inventory = require(script.Parent.Parent.Inventory)
local Island = require(script.Parent.Parent.Island)
local Match = require(script.Parent.Parent.Match)
local Rewards = require(script.Parent.Rewards)
local Survival = require(script.Parent.Parent.Survival)

local Shop = {
	-- The merchant is there, at the start and after every time he was away.
	opened = Signal.new() :: Signal.Signal<nil>,
}

local rule = Config.store
local place = Vector3.zero
local openedRemote = Remotes.create(Messages.opened)

local function isNear(player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil
		and root:IsA("BasePart")
		and (root.Position - place).Magnitude <= rule.reach + rule.reachSlack
end

local function canAct(userId: number): boolean
	return Match.canAct(userId) and Survival.isAlive(userId)
end

function Shop.visitor(player: Player): Store.Visitor
	return {
		canAct = canAct(player.UserId),
		isOpen = Island.canShopSell(),
		isNear = isNear(player),
	}
end

-- Returns what to tell the player, or nil. Nothing in here waits, so two requests can't spend the same money.
function Shop.buy(player: Player, id: any): string?
	local userId = player.UserId
	local good = Store.find(id)
	if good == nil then
		return nil
	end
	local item = Resources.items[good.item]
	local discount = Rewards.discount(userId)
	local visitor = Shop.visitor(player)
	local problem = Store.problem(good, {
		canAct = visitor.canAct,
		isOpen = visitor.isOpen,
		isNear = visitor.isNear,
		discount = discount,
		hasOne = item.onlyOne ~= nil and Inventory.count(userId, good.item) > 0,
		balance = Accounts.balance(userId),
	}) or Store.trade(good, Store.price(good, discount), {
		give = function(name, amount)
			return Inventory.give(userId, name, amount)
		end,
		take = function(name, amount)
			return Inventory.take(userId, name, amount)
		end,
		spend = function(amount)
			return Accounts.spend(userId, amount)
		end,
	})
	if problem then
		return problem
	end
	return `You bought {if good.amount > 1 then `{good.amount} ` else ""}{item.label}`
end

local function addPrompt(): ProximityPrompt
	local part = Instance.new("Part")
	part.Name = "Store"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.new(place)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Store"
	prompt.ObjectText = "Merchant"
	prompt.ActionText = "Buy or sell"
	prompt.MaxActivationDistance = rule.promptDistance
	-- The tent and the counter would hide it.
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = part
	part.Parent = Workspace
	return prompt
end

-- `mayAsk` limits how often a player can do something.
function Shop.start(mayAsk: (player: Player) -> boolean)
	place = Island.getShopSpot().Position + Vector3.new(0, rule.promptHeight, 0)
	local prompt = addPrompt()
	prompt.Triggered:Connect(function(player)
		-- Roblox trusts the client about where it is, so the distance is checked again.
		if mayAsk(player) and Store.visitProblem(Shop.visitor(player)) == nil then
			openedRemote:FireClient(player, place)
		end
	end)
	task.spawn(function()
		local wasSelling = false
		while true do
			local isSelling = Island.canShopSell()
			if isSelling and not wasSelling then
				Shop.opened:fire(nil)
			end
			wasSelling = isSelling
			prompt.Enabled = isSelling
			Workspace:SetAttribute(Messages.isSelling, isSelling)
			task.wait(rule.updateSeconds)
		end
	end)
end

return Shop
