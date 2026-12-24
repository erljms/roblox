-- Checks the whole project: formatting, types, tests, and that both places build.
-- Run it from the project folder with: lune run check

local fs = require("@lune/fs")
local process = require("@lune/process")

-- Keep this the same as the luau-lsp version in rokit.toml.
local TYPES_VERSION = "1.71.0"
local TYPES_URL =
	`https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/{TYPES_VERSION}/scripts/globalTypes.None.d.luau`
local CACHE = ".cache"
local TYPES_FILE = `{CACHE}/roblox-types-{TYPES_VERSION}.d.luau`

local failures = 0

local function run(name: string, program: string, args: { string })
	local ok, result = pcall(process.exec, program, args)
	if ok and result.ok then
		print(`ok    {name}`)
		return
	end

	failures += 1
	print(`FAIL  {name}`)
	if ok then
		print(result.stdout .. result.stderr)
	else
		print(`Could not run {program}. Is it installed? Try "rokit install".\n{result}`)
	end
end

if not fs.isDir(CACHE) then
	fs.writeDir(CACHE)
end

if not fs.isFile(TYPES_FILE) then
	-- curl instead of Lune's own download, which fails on cloud machines that use a proxy.
	run("download Roblox types", "curl", { "-fsSL", "--output", TYPES_FILE, TYPES_URL })
end

run("formatting", "stylua", { "--check", "src", "tests", ".lune" })

for _, place in { "lobby", "island" } do
	local project = `{place}.project.json`
	local sourcemap = `{CACHE}/{place}-sourcemap.json`
	run(`{place} sourcemap`, "rojo", { "sourcemap", project, "--output", sourcemap })
	run(`{place} types`, "luau-lsp", {
		"analyze",
		"--platform=roblox",
		`--sourcemap={sourcemap}`,
		`--definitions=@roblox={TYPES_FILE}`,
		"src/shared",
		`src/{place}`,
	})
	run(`{place} build`, "rojo", { "build", project, "--output", `{CACHE}/{place}.rbxl` })
end

run("tests", "lune", { "run", "tests/run" })

if failures > 0 then
	print(`\n{failures} checks failed`)
	process.exit(1)
end
print("\nEverything passed")
