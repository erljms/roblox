--!strict
-- Which living player a dead one watches. Plain rules, so the tests can check them.

local Watching = {}

-- `living` in the order to go through them: teammates first.
function Watching.order(living: { number }, team: { number }): { number }
	local list = table.clone(living)
	table.sort(list, function(first, second)
		local isFirstMate = table.find(team, first) ~= nil
		local isSecondMate = table.find(team, second) ~= nil
		if isFirstMate ~= isSecondMate then
			return isFirstMate
		end
		return first < second
	end)
	return list
end

-- 1 for the next one, -1 for the previous one, and 0 to stay. Nil when nobody is left.
function Watching.move(list: { number }, current: number?, step: number): number?
	local index = if current then table.find(list, current) else nil
	if index == nil then
		return list[1]
	end
	return list[(index - 1 + step) % #list + 1]
end

return Watching
