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

2. Clone the repo and install Rojo. Say yes if Rokit asks whether you trust `rojo-rbx/rojo`.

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

1. In the `roblox` folder, run this and leave it running:

   ```sh
   rojo serve
   ```

2. Open your place in Studio (a new Baseplate is fine to start with).
3. In the **Plugins** tab, click **Rojo**, then **Connect**. Keep the default address,
   `localhost:34872`.
4. Press **Play**. The Output window should show `Server started` and `Client started`.

Saving a file in `src/` now updates Studio. Edit scripts in `src/`, not in Studio: changes made
to synced scripts in Studio aren't saved back to this repo and can be overwritten.

## Folders

| Folder | Where it goes in Studio | What it's for |
| --- | --- | --- |
| `src/server` | `ServerScriptService.Server` | Code only the server runs |
| `src/client` | `StarterPlayer.StarterPlayerScripts.Client` | Code that runs on each player's device |
| `src/shared` | `ReplicatedStorage.Shared` | Modules both sides can use |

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

Maps, parts and models built in Studio are **not** in this repo. Save the place to Roblox to keep
them, and use Studio's Team Create to share it. If you're both in the same Team Create place,
only one of you should have Rojo connected at a time.
