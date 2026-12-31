--!strict
-- Starts everything on this player's screen that shows the weather.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local Ui = require(Shared:WaitForChild("Ui"))

local FloodWater = require(script:WaitForChild("FloodWater"))
local GraphicsButton = require(script:WaitForChild("GraphicsButton"))
local Lightning = require(script:WaitForChild("Lightning"))
local Mist = require(script:WaitForChild("Mist"))
local NoWaterJump = require(script:WaitForChild("NoWaterJump"))
local Notices = require(script:WaitForChild("Notices"))
local Pictures = require(script:WaitForChild("Pictures"))
local Puddles = require(script:WaitForChild("Puddles"))
local Pushing = require(script:WaitForChild("Pushing"))
local Rain = require(script:WaitForChild("Rain"))
local SeaEdge = require(script:WaitForChild("SeaEdge"))
local SeaWater = require(script:WaitForChild("SeaWater"))
local Slides = require(script:WaitForChild("Slides"))
local Stumbling = require(script:WaitForChild("Stumbling"))
local TestButtons = require(script:WaitForChild("TestButtons"))
local WetSoil = require(script:WaitForChild("WetSoil"))
local WindVoice = require(script:WaitForChild("WindVoice"))
local WindyWater = require(script:WaitForChild("WindyWater"))

local WeatherScreens = {}

function WeatherScreens.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local screen = Ui.screen("Weather", playerGui)
	FloodWater.start()
	SeaWater.start()
	SeaEdge.start()
	WindVoice.start()
	Pushing.start()
	Stumbling.start()
	NoWaterJump.start()
	Pictures.start()
	Rain.start()
	Mist.start()
	Puddles.start()
	WetSoil.start()
	WindyWater.start()
	Lightning.start()
	Notices.start(screen)
	Slides.start(screen)
	local topBar = Ui.topBar("MatchTopBar", playerGui)
	GraphicsButton.start(topBar)
	if Debug.enabled then
		TestButtons.start(screen, topBar)
	end
end

return WeatherScreens
