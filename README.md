# Baguio Survival

Our Roblox typhoon survival game. Who does what is in [docs/PHASES.md](docs/PHASES.md), and the working
rules for us and our Claudes are in [CLAUDE.md](CLAUDE.md).

Scripts live in this repo as Luau files, and
[Rojo](https://rojo.space/docs/v7/) syncs them into Roblox Studio.

## First-time setup

You need [Git](https://git-scm.com/downloads) and
[Roblox Studio](https://create.roblox.com/) installed.

1. Install [Rokit](https://github.com/rojo-rbx/rokit), which installs the right version of Rojo.

   Windows (PowerShell):

   ```powershell
   Invoke-RestMethod https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1 | Invoke-Expression
   ```

   macOS:

   ```sh
   curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash
   ```

   Then close and reopen your terminal.

2. Clone the repo and install the tools. Say yes when Rokit asks whether you trust each one. Run
   `rokit install` again whenever `rokit.toml` changes.

   ```sh
   git clone https://github.com/erljms/roblox.git
   cd roblox
   rokit install
   ```

3. Install the Rojo plugin into Studio, then restart Studio if it was open.

   ```sh
   rojo plugin install
   ```

## Connect Roblox Studio

The game is two Roblox places: the **lobby** and the **island**. Connect one at a time.

1. In the `roblox` folder, run one of these and leave it running:

   ```sh
   rojo serve lobby.project.json
   ```

   ```sh
   rojo serve island.project.json
   ```

2. Open that place in Studio (a new Baseplate is fine to start with). Don't sync the lobby and the island
   into the same place.
3. In the **Plugins** tab, click **Rojo**. Set the port to `34872` for the lobby or `34873` for the
   island, then click **Connect**.
4. Press **Play**. The Output window should show `Lobby server started` and `Lobby client started`, or
   the same two for the island.

Saving a file in `src/` now updates Studio. Edit scripts in `src/`, not in Studio: changes made
to synced scripts in Studio aren't saved back to this repo and can be overwritten.

## Check your work

Run this before you push. It checks formatting, types, tests, and that both places build:

```sh
lune run check
```

## Folders

| Folder | What it's for |
| --- | --- |
| `src/shared` | Code both places use, in `ReplicatedStorage.Shared` |
| `src/lobby/server`, `src/island/server` | Code only the server runs, in `ServerScriptService.Server` |
| `src/lobby/client`, `src/island/client` | Code that runs on each player's device, in `StarterPlayerScripts.Client` |
| `tests` | Tests that run without Studio |

The file name sets the script type: `Name.server.luau` is a Script, `Name.client.luau` is a
LocalScript, and `Name.luau` is a ModuleScript.

## Working together

Each phase gets its own branch, so we don't break each other's work. To start one:

```sh
git switch main
git pull
git switch -c phase-2-island
```

To save your work:

```sh
git add .
git commit -m "Say what you changed"
git push -u origin HEAD
```

When the phase is done and tested, merge its branch into `main`.

Code makes the lobby and the island. Parts and models added by hand in Studio are **not** in this repo.
If you're both in the same Team Create place, only one of you should have Rojo connected at a time.
