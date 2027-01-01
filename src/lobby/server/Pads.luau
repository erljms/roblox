--!strict
-- Notices when a player steps onto a pad. Standing on it doesn't count again, so a player who leaves the
-- queue isn't put straight back in.

local Players = game:GetService("Players")

-- How far above a pad still counts, so jumping onto it works.
local REACH_ABOVE = 10

export type Pads = {
	-- Call this regularly. Calls `onStep` with the pad's number for each player who just stepped on one.
	update: (self: Pads, onStep: (player: Player, padIndex: number) -> ()) -> (),
	forget: (self: Pads, player: Player) -> (),
}

local Pads = {}

function Pads.new(parts: { BasePart }): Pads
	local standingOn: { [Player]: number } = {}

	local function findPad(player: Player): number?
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root == nil or not root:IsA("BasePart") then
			return nil
		end
		for index, part in parts do
			local offset = root.Position - part.Position
			if
				-- The pads are circles.
				Vector2.new(offset.X, offset.Z).Magnitude <= part.Size.X / 2
				and offset.Y >= 0
				and offset.Y <= REACH_ABOVE
			then
				return index
			end
		end
		return nil
	end

	return {
		update = function(_self, onStep)
			for _, player in Players:GetPlayers() do
				local padIndex = findPad(player)
				if padIndex ~= standingOn[player] then
					standingOn[player] = padIndex :: any
					if padIndex then
						onStep(player, padIndex)
					end
				end
			end
		end,

		forget = function(_self, player)
			standingOn[player] = nil
		end,
	}
end

return Pads
