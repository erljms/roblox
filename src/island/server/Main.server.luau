--!strict
-- Island server entry point: runs once when a match's island starts, and starts every system.
--
-- Load order: a system may only require the ones above it in this list. Two systems that require each
-- other would both fail to load.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Debug = require(ReplicatedStorage.Shared.Config.Debug)

local Island = require(script.Parent.Island)
local Match = require(script.Parent.Match)
local Classes = require(script.Parent.Classes)
local Inventory = require(script.Parent.Inventory)
local Building = require(script.Parent.Building)
local Typhoon = require(script.Parent.Typhoon)
local Survival = require(script.Parent.Survival)
local Money = require(script.Parent.Money)

Island.start()
Classes.start()
Inventory.start()
Building.start()
Typhoon.start()
Survival.start()
Money.start()
-- Match starts last, so every system is already listening when it announces the first players.
Match.start()

if Debug.enabled then
	print("Island server started")
end
