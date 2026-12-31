--!strict
-- Short sounds for what players do: tools that hit, things that go into the bag, and pieces of houses that are
-- placed or break.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Sounds"))
local Resources = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local Messages = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))
local BagData = require(script.Parent.Parent:WaitForChild("Inventory"):WaitForChild("BagData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Site = require(Shared:WaitForChild("Building"):WaitForChild("Site"))
local Voices = require(script.Parent:WaitForChild("Voices"))

local ActionSounds = {}

local HOUSES_WAIT = 180
-- An attribute that every piece of a house has.
local PIECE_KIND = "Kind"

local function followSwings()
	-- What was hit may not have loaded here yet.
	Remotes.get("Swing").OnClientEvent
		:Connect(function(_character: Model?, _style: string, _number: number, target: BasePart?)
			local kind = target and target:GetAttribute(Messages.spotKind)
			local name = if type(kind) == "string" then Config.hits[kind] else nil
			if target == nil or name == nil then
				return
			end
			-- Exactly when the tool lands and the chips fly.
			task.wait(Resources.swing.hitSeconds)
			Voices.play(name, target.Position)
		end)
end

local function followBag()
	-- Nothing for the first one, because a bag that was already full isn't news. This never listens to the server's
	-- message itself: whoever connects first gets the early messages, and the bag's screen would miss them.
	local before: number? = nil
	BagData.changed:connect(function(state)
		local total = 0
		for _, amount in state.items do
			total += amount
		end
		if before and total > before then
			Voices.play("Pickup")
		end
		before = total
	end)
end

local function followHouses()
	-- Pieces that lost their support fall into Workspace itself.
	Workspace.ChildAdded:Connect(function(child)
		if child:IsA("Model") and child:GetAttribute(PIECE_KIND) then
			Voices.play("Break", child:GetPivot().Position)
		end
	end)
	local houses = Workspace:WaitForChild(Site.HOUSES, HOUSES_WAIT)
	if houses == nil then
		return
	end
	houses.DescendantAdded:Connect(function(piece)
		if not piece:IsA("Model") or piece:GetAttribute(PIECE_KIND) == nil then
			return
		end
		-- Houses also appear when someone walks up to them. Those load from further away than anyone can build.
		local character = Players.LocalPlayer.Character
		local at = piece:GetPivot().Position
		if character and (character:GetPivot().Position - at).Magnitude < Config.buildDistance then
			Voices.play("Build", at)
		end
	end)
end

function ActionSounds.start()
	followBag()
	task.spawn(followSwings)
	task.spawn(followHouses)
end

return ActionSounds
