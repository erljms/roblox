--!strict
-- Whether a steel brace fits on a piece. The martilyo screen explains it with the same words as the server.

local Config = require("../Config/Building")

local Brace = {}

-- Nil when it fits, or what to tell the player.
function Brace.problem(material: string, isBraced: boolean): string?
	local rule = Config.materials[material]
	if isBraced then
		return "This already has a brace"
	elseif rule.canBrace then
		return nil
	elseif rule.upgrade then
		return `Needs {Config.materials[rule.upgrade.next].label} first`
	end
	return "This can't take a brace"
end

return Brace
