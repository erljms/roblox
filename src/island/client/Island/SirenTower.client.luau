--!strict
-- Brings the siren tower to life: the watchman, the red light and the siren that the whole island hears. The
-- weather says what they do, so someone who joins in the middle sees and hears the same as everyone else.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Messages = require(Shared:WaitForChild("Typhoon"):WaitForChild("Messages"))
local Rules = Shared:WaitForChild("Island")
local PeopleRig = require(Rules:WaitForChild("PeopleRig"))
local SirenTower = require(Rules:WaitForChild("SirenTower"))
local SirenTowerShape = require(Rules:WaitForChild("SirenTowerShape"))
local Watchman = require(Rules:WaitForChild("Watchman"))

-- The server shares the models when the island is finished, which takes a while.
local MODELS_WAIT = 180
-- How quickly he changes pose and turns around. Higher is quicker. His hand has to keep up with the handle.
local POSE_SPEED, CRANK_SPEED = 8, 30
local TURN_SPEED = 6
local LIGHT_OFF = Color3.fromRGB(92, 30, 28)
-- Two copies of the sound play half a round apart, so a short sound has no gaps.
local VOICES = 2

local rule = Config.sirenTower

local shared = ReplicatedStorage:WaitForChild("Watchman", MODELS_WAIT)
if shared == nil then
	return
end
local island = Workspace:WaitForChild("Island")
local tower = island:WaitForChild("SirenTower")

local at = SirenTower.place()
local towerPlace = CFrame.new(at.x, at.y, at.z)
local platform = towerPlace * CFrame.new(0, SirenTowerShape.FLOOR_Y, 0)

-- The siren

local function makeVoices(): { Sound }
	local spot = Instance.new("Attachment")
	spot.Name = "Siren"
	spot.WorldPosition = platform.Position
	-- The terrain is always there. Parts far away may not be.
	spot.Parent = Workspace.Terrain
	local voices: { Sound } = {}
	for index = 1, VOICES do
		local voice = Instance.new("Sound")
		voice.Name = `Siren{index}`
		voice.SoundId = rule.sirenSound
		voice.Looped = true
		voice.Volume = 0
		-- Gets quieter evenly. The normal way would leave nothing of it on the beach. See SirenTower.loudness.
		voice.RollOffMode = Enum.RollOffMode.Linear
		voice.RollOffMinDistance = rule.fullDistance
		voice.RollOffMaxDistance = rule.silentDistance
		-- The echo from the mountains also ties the short sounds together.
		local echo = Instance.new("ReverbSoundEffect")
		echo.DecayTime = 3
		echo.Density = 1
		echo.Diffusion = 1
		echo.DryLevel = -2
		echo.WetLevel = 0
		echo.Parent = voice
		voice.Parent = spot
		table.insert(voices, voice)
	end
	return voices
end

local voices = makeVoices()
local level = 0

local function updateSound(isSounding: boolean, now: number, seconds: number)
	if level == 0 and not isSounding then
		return
	end
	level = SirenTower.nextLevel(level, isSounding, seconds)
	local speed, volume = SirenTower.sound(level, now)
	for index, voice in voices do
		if level == 0 then
			voice:Stop()
			continue
		end
		voice.PlaybackSpeed = speed
		voice.Volume = volume / VOICES
		-- Not before it has loaded, because its length is 0 until then.
		if voice.IsLoaded and not voice.IsPlaying then
			voice:Play()
			voice.TimePosition = voice.TimeLength * (index - 1) / VOICES
		end
	end
end

-- The light

local lightPart = tower:WaitForChild("Light") :: BasePart
local LIGHT_ON = lightPart.Color
local isLightOn = true

local function updateLight(state: string, now: number)
	local isOn = SirenTower.isLightOn(state, now)
	if isOn == isLightOn then
		return
	end
	isLightOn = isOn
	lightPart.Material = if isOn then Enum.Material.Neon else Enum.Material.SmoothPlastic
	lightPart.Color = if isOn then LIGHT_ON else LIGHT_OFF
	local glow = lightPart:FindFirstChildOfClass("PointLight")
	if glow then
		glow.Enabled = isOn
	end
end

-- The watchman

local folder = Instance.new("Folder")
folder.Name = "Watchman"

-- By model name. Arms and legs need more than one copy.
local copies: { [string]: { PVInstance } } = {}
local pose: PeopleRig.Pose? = nil
local yaw = 0

local crankModel = shared:WaitForChild(Watchman.CRANK):Clone() :: PVInstance
crankModel.Parent = folder

local function place(root: CFrame, placed: { PeopleRig.Placed })
	local used: { [string]: number } = {}
	for _, item in placed do
		local list = copies[item.model] or {}
		copies[item.model] = list
		local index = (used[item.model] or 0) + 1
		used[item.model] = index
		local copy: PVInstance? = list[index]
		if copy == nil then
			local template = shared:FindFirstChild(item.model)
			if template == nil then
				continue
			end
			copy = template:Clone() :: PVInstance
			list[index] = copy :: PVInstance
		end
		local model = copy :: PVInstance
		local spot, turn = item.place, item.turn
		model:PivotTo(
			root
				* CFrame.fromMatrix(
					Vector3.new(spot[1], spot[2], spot[3]),
					Vector3.new(turn[1][1], turn[2][1], turn[3][1]),
					Vector3.new(turn[1][2], turn[2][2], turn[3][2]),
					Vector3.new(turn[1][3], turn[2][3], turn[3][3])
				)
		)
		if model.Parent == nil then
			model.Parent = folder
		end
	end
	-- Copies that aren't used now, like the binoculars, leave the world.
	for name, list in copies do
		if used[name] == nil then
			for _, copy in list do
				copy.Parent = nil
			end
		end
	end
end

local function updateWatchman(mode: Watchman.Mode, since: number, now: number, seconds: number)
	local camera = Workspace.CurrentCamera
	if
		camera == nil
		or (camera.CFrame.Position - platform.Position).Magnitude > rule.viewDistance
	then
		folder.Parent = nil
		-- So he doesn't slide from here when someone comes back.
		pose = nil
		return
	end
	local state = Watchman.at(mode, since, now)
	local target = Watchman.pose(state)
	local before = pose
	if before then
		local speed = if state.activity == "Crank" then CRANK_SPEED else POSE_SPEED
		target = PeopleRig.fade(before, target, 1 - math.exp(-seconds * speed))
		local turn = (state.yaw - yaw + 180) % 360 - 180
		yaw += turn * (1 - math.exp(-seconds * TURN_SPEED))
	else
		yaw = state.yaw
	end
	pose = target

	local placed = PeopleRig.merchant(target, Watchman.face(state), Watchman.tool(state))
	place(platform * CFrame.new(state.x, 0, state.z) * CFrame.Angles(0, math.rad(yaw), 0), placed)
	-- The handle belongs to the siren, not to him, so it has its own place on the tower.
	local crank = SirenTowerShape.CRANK
	crankModel:PivotTo(
		towerPlace
			* CFrame.new(crank.x, crank.y, crank.z)
			* CFrame.Angles(math.rad(Watchman.crankAngle(state)), 0, 0)
	)
	folder.Parent = Workspace
end

-- What he does now, and since when. Whoever joins in the middle finds him already there.
local mode = Watchman.modeOf(tostring(Workspace:GetAttribute(Messages.state)))
local modeAt = -math.huge

RunService.Heartbeat:Connect(function(seconds)
	local state = tostring(Workspace:GetAttribute(Messages.state))
	local now = Workspace:GetServerTimeNow()
	local newMode = Watchman.modeOf(state)
	if newMode ~= mode then
		mode, modeAt = newMode, now
	end
	updateSound(state == "Siren", now, seconds)
	updateLight(state, now)
	updateWatchman(mode, now - modeAt, now, seconds)
end)
