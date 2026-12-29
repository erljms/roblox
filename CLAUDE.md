# Baguio Survival

A Roblox typhoon survival game, built by the owner and their brother, each with their own Claude. This file is for
both Claudes. Read it fully before you do anything.

## Read these first

1. This file: how we work and the standards.
2. [docs/PHASES.md](docs/PHASES.md): who does which phase, what is ready to start, and how the phases connect.
3. [The design](docs/superpowers/specs/2026-12-24-baguio-survival-design.md): what the game does, with all
   the numbers. **It is approved. Follow it.** For your phase, read its section plus "Intent",
   "Constraints" and "Match timeline".
4. [notes/Home.md](notes/Home.md): the project's memory. Then open the notes it links to that fit your task: `Decisions`,
   `Lessons`, `Testing` and `Roblox facts`.

If the notes disagree with the design, the design wins. `notes/Baguio Survival.md` is the owner's first ideas in Taglish,
and is out of date.

**Keep the notes up to date.** Before you finish a task, add what the next Claude can't see in the code, the plans or the
design: a decision and its reason, a mistake that cost time, or what was tested. One line each, with a date. Correct a
line that is no longer true. If nothing is worth adding, add nothing. This repo is public, so no personal details.

## Whose work is this?

- **Owner:** GitHub user `erljms`. Phases 1, 4, 6, 7 and the foundation.
- **Brother:** Phases 2, 3, 5, 8.

If you can't tell which one you're working with, ask once. Work only on that person's phases. If the job
needs a change in the other person's phase, tell your person what is needed so they can agree on it
together; don't change it yourself.

## The game in short

Up to 40 players queue in a lobby and travel to a fresh island. They gather resources, build a house and
try to survive 50 days, about 2 hours. High ground has strong wind and no flood. Low ground has weak
wind and floods. Two Signal No. 5 typhoons come in the last week. Whoever is alive at the end wins.

Never break these rules:

- **No safe place.** Don't add a spot, item or class that makes a house or preparation unnecessary.
- **Signal sets the wind. Rain length sets the flood.** They are separate, so a long Signal No. 1 can
  flood chest deep.
- **Houses are safe from other players.** No breaking, no stealing.
- **Every match starts equal.** Bought gear lasts one match. Only classes and leftover money are kept.
- **Nothing is Robux-only.** Classes give about 15-20%, never immunity.
- **Dangers are announced or marked** before they hit.

If something isn't in the design, pick the simplest option that keeps these rules and tell your person
what you picked. If it would change how the game plays, ask first.

## How to do a phase

1. Check in `docs/PHASES.md` that the phase belongs to your person and is ready to start.
2. Pull the newest `main` and make a branch named `phase-<number>-<name>`, like `phase-2-island`. If your
   session was given a branch, use that one.
3. Write a short build plan in `docs/plans/phase-<number>.md`: files, functions, order, and how each part
   will be tested. Get your person's OK before coding.
4. Build it in small steps. Commit each one that works.
5. Run `lune run check` until everything passes. Then check the phase against "Done when" in `docs/PHASES.md`, playing it in Studio with your person.
6. Set the phase's status in `docs/PHASES.md`. Then ask your person before merging into `main`.

Never push unfinished work to `main`, never force-push, and never rewrite the other person's commits.

## Code standards

- Luau, with `--!strict` at the top of every file. Tabs for indentation, double quotes.
- `PascalCase` for modules and files, `camelCase` for functions and variables, `UPPER_CASE` for constants.
- Start each file with a comment saying what it does. Comment on why, not what.
- One job per file. Split a file that grows past about 300 lines.
- Use `task.wait`, `task.spawn` and `task.delay`, never `wait`, `spawn` or `delay`.
- Get services with `game:GetService`.
- **Numbers go in config:** prices, damage, times and limits live in `src/shared/Config/<Phase>.luau`, one
  file per phase, so the two of you don't edit the same file.
- Player-facing text is English with Filipino item names, like Kahoy, Bato, Pako, Yero and Kapote.
- Code, comments and docs are in English.

**Server and client**

- The server decides resources, building, damage, money and lives. The client only asks and displays.
- Check every value a client sends: type, range, distance, ownership and how often. Never trust an
  amount, price or position from a client.
- Wrap data store, teleport and purchase calls in `pcall`, and handle failure.
- Never save player data in a way that can pay the same money twice or lose it on a disconnect.

**Performance:** 40 players, many on phones, and up to 6,000 building pieces.

- Don't run a loop per building piece or per tree. Use one loop that handles them in batches.
- Clean up connections and objects when a player leaves or a piece is destroyed.
- Rain, fog, wind and sounds run on the client.

**Island and maps:** code generates them. Parts placed by hand in Studio are not saved in this repo.

## Folders

| Folder | What's inside |
| --- | --- |
| `src/shared` | Code used by both places: `Config/`, `Contracts` (what each system offers), `Signal`, `Remotes` (server and client messages), `RateLimit`, and `Ui` (buttons and panels, so our screens match) |
| `src/lobby/server`, `src/lobby/client` | The lobby place |
| `src/island/server/<System>` | One folder per island system: `Match`, `Island`, `Inventory`, `Building`, `Typhoon`, `Survival`, `Money`, `Classes` |
| `src/island/client/<System>` | Screens and effects for that system |
| `tests` | Tests that run outside Studio, named `<Module>.spec.luau` |

The lobby and island are separate Roblox places: `lobby.project.json` and `island.project.json`.

How island systems work together:

- A system talks to another only through the functions in `src/shared/Contracts.luau`. They are explained
  in "How the phases connect" in `docs/PHASES.md`. Keep the `: Contracts.<System>` type on your system.
- `src/island/server/Main.server.luau` lists the systems in load order. A system may only `require` the
  ones above it. `Island` is first, because `Match` needs its spawn points.
- Do setup inside `start()`, and connect to other systems' signals there. `Match` starts last, so
  `playerJoined` also reaches you for players who were already in the server.
- Every system began as a stand-in that does almost nothing. Your phase replaces the insides of its own.

## Testing

- Before every push, run this from the project folder. It checks formatting, types, tests, and that both
  places build:

  ```sh
  lune run check
  ```

  To fix formatting: `stylua src tests .lune`. To run only the tests: `lune run tests/run`. If a tool is
  missing, run `rokit install`.
- Put rules and math, such as flood depth, typhoon schedule and payouts, in modules that don't touch
  Roblox objects, and write tests for them first. In those modules, load other files with a relative path
  like `require("./Signal")`, because `game` and `task` don't exist in the test runner.
- The check can't tell whether the game runs. Only Studio can.
- Test everything else in Studio, with 2 or more players for anything shared. Say exactly what was tested
  and what wasn't.
- Studio can test teleports between the lobby and island, once both are published to the same experience,
  even privately. `game.PrivateServerId` is empty there, so test in the published game too.

## Safety

This repo is public. Never commit passwords, keys, `.env` files or personal details.
