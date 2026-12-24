# Foundation build plan

**For:** the owner's side, round 0. Phases 1 and 2 can start coding once this is merged into `main`.

**Goal:** split the project into a lobby and an island, put a working stand-in behind every function in
"How the phases connect", and give both Claudes one command that checks everything.

**Spec:** [the design](../superpowers/specs/2026-12-24-baguio-survival-design.md) and
[PHASES.md](../PHASES.md). The standards in [CLAUDE.md](../../CLAUDE.md) apply to every task.

## Decisions

- **Two Rojo projects, one repo.** `lobby.project.json` serves on port 34872 and `island.project.json` on
  34873, so both can run at once. `default.project.json`, `src/server` and `src/client` go away.
- **The connections become types.** `src/shared/Contracts.luau` holds one type per system, copied from
  PHASES.md. Each system declares itself as that type, so a missing or changed function fails the check.
- **Systems load in one order:** Match, Classes, Island, Inventory, Building, Typhoon, Survival, Money. A
  system may only `require` systems before it. This prevents two systems from waiting on each other.
- **Each system has `start()`**, called once by `src/island/server/Main.server.luau` in that order.
- **Tools, pinned in `rokit.toml`:** rojo 7.8.1, StyLua 2.7.0 (formatting), luau-lsp 1.71.0 (checks types
  against the real Roblox API), Lune 0.11.2 (runs tests outside Studio).
- **Rules and math use relative requires** like `require("./Signal")` and never touch `game`, so Lune can
  test them.

## Task 1: Tools and the check command

Files: `rokit.toml`, `stylua.toml`, `.gitignore`, `.lune/check.luau`, `tests/run.luau`,
`tests/Signal.spec.luau`, `src/shared/Signal.luau`

- `Signal.new<T>(): Signal<T>` with `connect(handler): () -> ()` (returns a disconnect function) and
  `fire(value)`.
- Tests, written first:
  - every connected handler gets the value
  - a disconnected handler gets nothing
  - disconnecting inside a handler doesn't skip the next handler
  - a handler that errors doesn't stop the others
- `lune run check` runs formatting, types for both places, tests, and a Rojo build of both places. It
  prints each result and fails if any one fails. The Roblox type file is downloaded once from the pinned
  luau-lsp version into a git-ignored `.cache` folder.
- **Proof:** the tests fail before `Signal` exists and pass after.

## Task 2: Lobby and island projects

Files: `lobby.project.json`, `island.project.json`, `src/lobby/server/Main.server.luau`,
`src/lobby/client/Main.client.luau`, `src/island/server/Main.server.luau`,
`src/island/client/Main.client.luau`, `src/shared/Config/Debug.luau`. Removes the old entry scripts,
`src/shared/Config.luau` and `default.project.json`.

- Each script prints `Lobby server started`, `Lobby client started`, `Island server started` or
  `Island client started` when `Debug.enabled` is true.
- The lobby server makes a plain floor and a spawn, so it runs in an empty place. Phase 1 replaces it.
- **Proof:** both projects build.

## Task 3: Contracts and stand-ins

Files: `src/shared/Contracts.luau` and `src/island/server/<System>/init.luau` for all 8 systems.

| System | What the stand-in does |
| --- | --- |
| Match | Players in the server; each is their own team; class is `"Survivor"`; nobody is away; `finish` only prints |
| Classes | Every bonus is 1 |
| Island | Flat ground, all `"Low"`, one spawn, no resource spots or landslide areas, building allowed |
| Inventory | Counts items in memory, no carry limit |
| Building | No pieces, nobody indoors, no homes |
| Typhoon | Day 1, no typhoon, no wind, no water |
| Survival | Everyone alive, nobody out, damage does nothing |
| Money | Balance in memory, starting at 0; `spend` fails if there isn't enough |

- `Match.playerJoined` and `Match.playerAway` fire for real, including for players who joined before the
  script ran. Other events exist but never fire.
- Stand-ins that keep per-player data are keyed by user id.
- **Proof:** the check passes; removing one function from a stand-in makes it fail.

## Task 4: Docs

- `CLAUDE.md`: the check command, the load-order rule, the pure-module rule, and that the folders now exist.
- `README.md`: `rojo serve lobby.project.json` and `rojo serve island.project.json`, and the new folders.
- `docs/PHASES.md`: Foundation status, and a pointer from the function list to `Contracts.luau`.

## Done when

1. `lune run check` passes.
2. The owner opens each place in Studio through Rojo, presses Play, stands on the floor, and Output shows
   the two started messages with no errors. **Claude can't do this from the cloud.**

Then it is merged into `main`, with the owner's OK.

## Not included

Queues, teleports, real terrain, saving, or any screen. Those belong to the phases.
