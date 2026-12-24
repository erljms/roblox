-- Runs every tests/*.spec.luau file outside Studio. A spec returns a table of test name -> function,
-- and a test fails by erroring.

local fs = require("@lune/fs")
local process = require("@lune/process")

local passed = 0
local failed = 0

for _, fileName in fs.readDir("tests") do
	local specName = string.match(fileName, "^(.+)%.spec%.luau$")
	if specName == nil then
		continue
	end

	local tests = require(`./{specName}.spec`) :: { [string]: () -> () }
	for testName, test in tests do
		local ok, problem = pcall(test)
		if ok then
			passed += 1
		else
			failed += 1
			print(`FAIL {specName}: {testName}\n     {problem}`)
		end
	end
end

print(`{passed} passed, {failed} failed`)

-- Finding no tests means they were moved or renamed, which must not look like a pass.
if failed > 0 or passed == 0 then
	process.exit(1)
end
