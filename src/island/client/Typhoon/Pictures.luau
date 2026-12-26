--!strict
-- Pictures for the rain, to compare with our own shapes in tests. Writes in Output who made each one, what kind of
-- thing it is and whether it loads. Where a picture doesn't load, our shape stays.

local ContentProvider = game:GetService("ContentProvider")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))

local Pictures = {}

local ids = Config.look.pictures
local IMAGE = Enum.AssetType.Image.Value

-- They aren't ours, so a published game never loads them, not even one that still has the test buttons.
local isAllowed = Debug.enabled and RunService:IsStudio()
local isOn = false
local loaded: { [string]: string } = {}

-- What to put in a Texture or Image, or nil when our own shape has to be shown.
function Pictures.get(name: string): string?
	return if isOn then loaded[name] else nil
end

function Pictures.isAllowed(): boolean
	return isAllowed
end

function Pictures.isOn(): boolean
	return isOn
end

function Pictures.setOn(on: boolean)
	isOn = on and isAllowed
end

function Pictures.countText(): string
	local count, all = 0, 0
	for name in ids do
		all += 1
		if loaded[name] then
			count += 1
		end
	end
	return `{count} of {all}`
end

local function describe(id: number): string
	local ok, info: any = pcall(function()
		return MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.Asset)
	end)
	if not ok then
		return `no details: {info}`
	end
	local kind = if info.AssetTypeId == IMAGE
		then "an image"
		else `NOT an image but type {info.AssetTypeId}`
	local creator = if info.Creator then info.Creator.Name else "?"
	return `"{info.Name}" by {creator}, {kind}, marked as free: {info.IsPublicDomain}, `
		.. `text: {string.sub(info.Description or "", 1, 150)}`
end

local function load(name: string, id: number)
	local content = `rbxassetid://{id}`
	local label = Instance.new("ImageLabel")
	label.Image = content
	local status = Enum.AssetFetchStatus.None
	local ok, problem = pcall(function()
		ContentProvider:PreloadAsync({ label }, function(_, newStatus)
			status = newStatus
		end)
	end)
	label:Destroy()
	if ok and status == Enum.AssetFetchStatus.Success then
		loaded[name] = content
		print(`Rain picture {name} ({id}): LOADED. {describe(id)}`)
	else
		local reason = if ok then status.Name else problem
		warn(`Rain picture {name} ({id}): DID NOT LOAD ({reason}). {describe(id)}`)
	end
end

function Pictures.start()
	if not isAllowed then
		return
	end
	for name, id in ids do
		task.spawn(load, name, id)
	end
end

return Pictures
