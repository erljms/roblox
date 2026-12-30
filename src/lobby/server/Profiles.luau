--!strict
-- The saved money and classes of everyone in this lobby. What we remember here is only for showing and choosing: every
-- change starts from what is stored.

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bonus = require(ReplicatedStorage.Shared.Classes.Bonus)
local Classes = require(ReplicatedStorage.Shared.Config.Classes)
local LobbyState = require(ReplicatedStorage.Shared.LobbyState)
local Money = require(ReplicatedStorage.Shared.Config.Money)
local Record = require(ReplicatedStorage.Shared.Save.Record)
local SaveStore = require(ReplicatedStorage.Shared.Save.SaveStore)

type Profile = {
	-- Nil until it loaded.
	record: Record.Record?,
	hasFailed: boolean,
	-- Classes from a game pass. Never saved, because a pass can be refunded.
	passes: { [string]: boolean },
	isCheckingPasses: boolean,
	-- True until Roblox answered about every pass.
	needsPasses: boolean,
	isBusy: boolean,
	-- Counts what we changed, so a slow answer from before a change can tell that it is outdated.
	changes: number,
}

local Profiles = {}

local NOT_LOADED = "Your saved money hasn't loaded yet."
-- Roblox can need a moment to know about a new pass.
local PASS_TRIES, PASS_WAIT = 5, 2

-- By user id.
local profiles: { [number]: Profile } = {}
-- Whose new pass we are asking Roblox about.
local checking: { [number]: boolean } = {}

local function loadPasses(userId: number, profile: Profile)
	if profile.isCheckingPasses then
		return
	end
	profile.isCheckingPasses = true
	local hasFailed = false
	for _, class in Classes do
		if class.passId ~= 0 then
			local ok, isOwned = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(userId, class.passId)
			end)
			-- After an error we don't know, so then nothing changes.
			if ok then
				profile.passes[class.id] = isOwned
			else
				hasFailed = true
			end
		end
	end
	profile.needsPasses = hasFailed
	profile.isCheckingPasses = false
end

local function load(userId: number)
	local profile = profiles[userId]
	if profile == nil then
		return
	end
	-- Beside the record, so slow passes don't hold up the money. Asked again only when it failed.
	if profile.needsPasses then
		task.spawn(loadPasses, userId, profile)
	end
	local changes = profile.changes
	local record = SaveStore:load(userId)
	if record == nil then
		profile.hasFailed = true
	elseif not profile.isBusy and profile.changes == changes then
		profile.record = record
	end
end

-- Runs `action`, one at a time for each player. Returns what to tell them.
local function change(userId: number, action: (Profile, Record.Record) -> string?): string?
	local profile = profiles[userId]
	if profile == nil or profile.isBusy then
		return nil
	end
	local record = profile.record
	if record == nil then
		return NOT_LOADED
	end
	profile.isBusy = true
	local text = action(profile, record)
	profile.changes += 1
	profile.isBusy = false
	return text
end

-- `id` comes from a client, so it can be anything. Waits until it is saved.
function Profiles.buy(userId: number, id: any): string?
	local class = Bonus.find(id)
	if class == nil then
		return nil
	end
	return change(userId, function(profile, record)
		if Record.has(record, class.id, profile.passes) then
			return `You already have {class.name}.`
		end
		local after, problem = SaveStore:buy(userId, class.id)
		profile.record = after or record
		if problem == nil then
			return `You are now a {class.name}!`
		elseif problem == "TooExpensive" then
			return "You don't have enough saved money."
		end
		return "Couldn't buy it. Please try again."
	end)
end

function Profiles.choose(userId: number, id: any): string?
	local class = Bonus.find(id)
	if class == nil then
		return nil
	end
	return change(userId, function(profile, record)
		if not Record.has(record, class.id, profile.passes) then
			return `You don't have {class.name} yet.`
		end
		-- Right away, so a match that starts now already has it.
		local before = record.class
		record.class = class.id
		if SaveStore:choose(userId, class.id) then
			return nil
		end
		-- Or the next reload would change it back without a word.
		record.class = before
		return `Couldn't switch to {class.name}. Please try again.`
	end)
end

-- False when some of their classes may be missing.
function Profiles.isReady(userId: number): boolean
	local profile = profiles[userId]
	return profile ~= nil and profile.record ~= nil and not profile.needsPasses
end

-- The free class when nothing loaded.
function Profiles.classOf(userId: number): string
	local profile = profiles[userId]
	local record = profile and profile.record
	return if profile and record then Record.inUse(record, profile.passes) else Bonus.FREE
end

-- Someone can start a match right after they joined or bought a class, so give that a moment to finish.
function Profiles.waitFor(userIds: { number })
	local function isLoading(): boolean
		for _, userId in userIds do
			local profile = profiles[userId]
			if profile then
				local isWaiting = profile.record == nil and not profile.hasFailed
				if isWaiting or profile.isBusy or profile.isCheckingPasses then
					return true
				end
			end
		end
		return false
	end
	local waited = 0
	while isLoading() and waited < Money.saving.loadingSeconds do
		waited += task.wait(0.1)
	end
end

function Profiles.getState(userId: number): LobbyState.ProfileState
	local profile = profiles[userId]
	local record = profile and profile.record
	if profile == nil or record == nil then
		return {
			status = if profile and profile.hasFailed then "Failed" else "Loading",
			money = 0,
			classes = { Bonus.FREE },
			class = Bonus.FREE,
			isBusy = false,
		}
	end
	local owned = {}
	for _, class in Classes do
		if Record.has(record, class.id, profile.passes) then
			table.insert(owned, class.id)
		end
	end
	return {
		status = "Ready",
		money = record.money,
		classes = owned,
		class = Record.inUse(record, profile.passes),
		isBusy = profile.isBusy,
	}
end

-- Only for testing. The caller checks that.
function Profiles.addTestMoney(userId: number)
	SaveStore:pay(userId, HttpService:GenerateGUID(false), Money.testSavedMoney)
	load(userId)
end

-- A client can fake the end of a purchase, so ask Roblox whether they really have the pass.
local function onPassBought(player: Player, passId: number, wasBought: boolean)
	local profile = profiles[player.UserId]
	-- One check at a time, or a cheater could make us ask Roblox without end.
	if not wasBought or profile == nil or checking[player.UserId] then
		return
	end
	for _, class in Classes do
		if class.passId == passId and passId ~= 0 then
			checking[player.UserId] = true
			for _ = 1, PASS_TRIES do
				loadPasses(player.UserId, profile)
				if profile.passes[class.id] then
					break
				end
				task.wait(PASS_WAIT)
			end
			checking[player.UserId] = nil
		end
	end
end

local function add(player: Player)
	profiles[player.UserId] = {
		record = nil,
		hasFailed = false,
		passes = {},
		isCheckingPasses = false,
		needsPasses = true,
		isBusy = false,
		changes = 0,
	}
	load(player.UserId)
end

function Profiles.start()
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		task.spawn(add, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		profiles[player.UserId] = nil
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(onPassBought)

	task.spawn(function()
		while true do
			task.wait(Money.saving.reloadSeconds)
			for userId in profiles do
				task.spawn(load, userId)
			end
		end
	end)
end

return Profiles
