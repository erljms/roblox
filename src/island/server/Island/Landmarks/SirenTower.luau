--!strict
-- Puts the siren tower on the peak, with its fence and signs, and shares the parts of the watchman with the
-- players. SirenTower.client moves him, blinks the light and plays the siren.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = ReplicatedStorage.Shared.Island
local MerchantFaces = require(Rules.MerchantFaces)
local SirenFence = require(Rules.SirenFence)
local TowerRules = require(Rules.SirenTower)
local SirenTowerShape = require(Rules.SirenTowerShape)
local WatchmanShape = require(Rules.WatchmanShape)

local PartMaker = require(script.Parent.PartMaker)
local PlantModels = require(script.Parent.Parent.PlantModels)

local SirenTower = {}

local BOARD = Color3.fromRGB(250, 247, 238)
local RED = Color3.fromRGB(186, 32, 32)
local INK = Color3.fromRGB(30, 28, 30)
local STEEL = Color3.fromRGB(146, 152, 156)
-- Large enough for their shadow to matter.
local SHADOWS =
	{ Feet = true, Legs = true, Platform = true, Roof = true, Horns = true, Cabin = true }
local LIGHT_RANGE, LIGHT_BRIGHTNESS = 60, 3

local function towerPlace(): CFrame
	local at = TowerRules.place()
	return CFrame.new(at.x, at.y, at.z)
end

local function placeOf(placed: SirenFence.Placed): CFrame
	return towerPlace()
		* CFrame.new(placed.x, placed.y, placed.z)
		* CFrame.Angles(0, math.rad(placed.yaw), 0)
end

local function addTower(model: Model)
	local place = towerPlace()
	for name, pieces in SirenTowerShape.loose do
		for _, piece in pieces do
			local part = PlantModels.part(piece)
			part.Name = name
			part.CFrame = place * part.CFrame
			part.CastShadow = SHADOWS[name] == true
			part.Parent = model
		end
	end
	local joined = PlantModels.build(SirenTowerShape.joined)
	for _, child in joined:GetChildren() do
		local piece = child :: PVInstance
		if piece:IsA("BasePart") then
			piece.CastShadow = SHADOWS[piece.Name] == true
		end
		piece:PivotTo(place)
		piece.Parent = model
	end
	joined:Destroy()

	local light = model:FindFirstChild("Light")
	if light then
		local glow = Instance.new("PointLight")
		glow.Color = Color3.fromRGB(255, 60, 44)
		glow.Range = LIGHT_RANGE
		glow.Brightness = LIGHT_BRIGHTNESS
		glow.Parent = light
	end
end

local function addWords(board: Part)
	local gui = Instance.new("SurfaceGui")
	-- The board's +z side, away from the tower.
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.Parent = board
	local frame = Instance.new("Frame")
	frame.Position = UDim2.fromScale(0.03, 0.05)
	frame.Size = UDim2.fromScale(0.94, 0.9)
	frame.BackgroundTransparency = 1
	frame.Parent = gui
	local border = Instance.new("UIStroke")
	border.Color = RED
	border.Thickness = 8
	border.Parent = frame
	-- One word on each line, so they are as big as they can be.
	for index, word in string.split(SirenFence.WORDS, " ") do
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0.05, if index == 1 then 0.06 else 0.5)
		label.Size = UDim2.fromScale(0.9, 0.44)
		label.Font = Enum.Font.GothamBlack
		label.TextScaled = true
		label.TextColor3 = if index == 1 then RED else INK
		label.Text = word
		label.Parent = frame
	end
end

local function addFence(model: Model)
	local templates = PlantModels.build(SirenFence.models)
	for _, panel in SirenFence.panels() do
		local template = templates:FindFirstChild(panel.model)
		if template then
			local copy = template:Clone() :: PVInstance
			copy:PivotTo(placeOf(panel))
			copy.Parent = model
		end
	end
	templates:Destroy()

	local size = SirenFence.SIGN_SIZE
	for _, sign in SirenFence.signs() do
		local board = PartMaker.make(
			"Sign",
			Vector3.new(size[1], size[2], size[3]),
			placeOf(sign),
			Enum.Material.SmoothPlastic,
			BOARD,
			model
		)
		-- The block below keeps players away from it.
		board.CanCollide = false
		board.CanTouch = false
		board.CanQuery = false
		addWords(board)
	end
end

-- The only thing here that players bump into.
local function addBlock(model: Model)
	local block = TowerRules.block()
	local part = PartMaker.make(
		"KeepOut",
		Vector3.new(block.size[1], block.size[2], block.size[3]),
		towerPlace() * CFrame.new(0, block.y, 0),
		Enum.Material.Metal,
		STEEL,
		model
	)
	part.Transparency = 1
	part.CastShadow = false
	part.CanTouch = false
end

local function shareWatchman()
	local models = table.clone(WatchmanShape.models)
	models.FaceWorried = MerchantFaces.models.FaceWorried
	local folder = PlantModels.build(models)
	folder.Name = "Watchman"
	-- Last, so a client that finds it finds everything in it.
	folder.Parent = ReplicatedStorage
end

function SirenTower.build(parent: Instance)
	local model = PartMaker.model("SirenTower", parent)
	-- Players on the beach have to see it too, and Roblox normally hides what is far away.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	addTower(model)
	addFence(model)
	addBlock(model)
	shareWatchman()
end

return SirenTower
