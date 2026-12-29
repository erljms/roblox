--!strict
-- The bonuses of this player's own class, for the screens and for moving. The server decides the class.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bonus = require(Shared:WaitForChild("Classes"):WaitForChild("Bonus"))
local Contracts = require(Shared:WaitForChild("Contracts"))

local MyClass = {}

local player = Players.LocalPlayer

function MyClass.bonus(id: Contracts.BonusId): number
	local class = player:GetAttribute(Bonus.ATTRIBUTE)
	return if type(class) == "string" then Bonus.of(class, id) else 1
end

-- Calls `update` now and whenever the class changes.
function MyClass.follow(update: () -> ())
	player:GetAttributeChangedSignal(Bonus.ATTRIBUTE):Connect(update)
	update()
end

return MyClass
