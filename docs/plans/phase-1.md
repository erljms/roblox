# Phase 1 build plan: Joining

**For:** the owner. **Design:** [Phase 1 in the design](../superpowers/specs/2026-12-24-baguio-survival-design.md).
The standards in [CLAUDE.md](../../CLAUDE.md) apply to every task.

**Goal:** players join a lobby, form teams, queue or start a private match, travel to their own island,
can leave and rejoin, and come back to the lobby at the end.

## How it works

```
Lobby server                              Island server (one per match)
  pad is ready                              reads the match record and claims it
  → make a match id                         → lets in only players on the record
  → save the match record    ─ teleport →   → tracks who is here and who is away
  → send everyone                           → match over: delete record, send all to lobby
```

- **Match id:** a new GUID from the lobby, used as `TeleportOptions.ReservedServerId`. The first teleport
  with it creates the server, and later ones go to the same server. `ReserveServer` is deprecated.
- **Match record:** kept in MemoryStore for 3 hours. It holds the teams and whether an island has claimed
  it. A second small entry per player points to their match, which is how the lobby knows to offer Rejoin.
- **Stale rejoin:** Roblox makes a *new* server if the old one is gone. That new server finds the record
  already claimed, deletes it, and sends the player back to the lobby with a message.
- **The island trusts the record, not the player.** Teleport data can be read by the client, so it only
  carries the match id and is used only in Studio, where `PrivateServerId` is empty.
- **Playing the island place directly in Studio** still works with no lobby: everyone is let in, each as
  their own team. The brother's phases depend on this.

## Things the design didn't settle

1. **A solo player can't rejoin.** Roblox closes a server soon after its last player leaves, and the match
   goes with it. The same is true when a whole team or everyone in a match leaves. The design says the
   match ends when everyone is gone, but the old "Done when" also asked for solo rejoin, which can't work.
2. **Queueing is by stepping on a pad, and leaving is by a button.** Players can walk around while waiting.
3. **The team leader queues the whole team.** Any member can take the team out of the queue. If the leader
   leaves, the next member leads. Changing the team while queued takes it out of the queue.
4. **Invites last 30 seconds.**
5. **Starting a private match uses a prompt**, so nobody starts one by walking over it.
6. **Starting a new match gives up the old one.** The Rejoin card says so.
7. **Rejoining puts you at a spawn point,** not where you were standing.

## Numbers: `src/shared/Config/Joining.luau`

| Setting | Value |
| --- | --- |
| Queue sizes, and open at launch | 10, 20, 30, 40; 10 and 20 open |
| Countdown at half full | 60 seconds |
| Team size | 5 |
| Invite lasts | 30 seconds |
| Match record lasts | 3 hours |
| Teleport tries, and wait between | 3 tries, 2 seconds; 15 when Roblox says `Flooded` |
| Result screen before going back | 10 seconds |

`src/shared/Config/Places.luau` holds the lobby and island place ids. They aren't secret.

## Task 1: Queue rules

`src/lobby/server/Queue.luau`, `tests/Queue.spec.luau`, `src/shared/Config/Joining.luau`

```lua
type Group = { number }                              -- user ids that must stay together
Queue.new(size: number, startAt: number, countdown: number): Queue
queue:add(group: Group): boolean                     -- false if it doesn't fit or someone is already in
queue:remove(userId: number)                         -- takes out that player's whole group
queue:has(userId: number): boolean
queue:count(): number
queue:secondsLeft(now: number): number?              -- nil when no countdown is running
queue:takeReady(now: number): { Group }?             -- the groups to launch, and empties the queue
```

Tests, size 10 and countdown 60:

- 10 players launch at once
- 4 players: no countdown; the 5th starts it; launches at 60 seconds and not at 59
- dropping from 5 to 4 stops the countdown, and reaching 5 again restarts it at 60
- a group of 5 is refused when 6 are in, and the count stays 6
- removing one member removes the group
- after a launch the queue is empty and has no countdown

## Task 2: Team rules

`src/lobby/server/Teams.luau`, `tests/Teams.spec.luau`

```lua
Teams.new(maxSize: number, inviteSeconds: number): Teams
teams:getMembers(userId: number): { number }         -- leader first; just this player when solo
teams:isLeader(userId: number): boolean              -- true when solo
teams:invite(from: number, to: number, now: number): boolean
teams:accept(from: number, to: number, now: number): boolean
teams:decline(from: number, to: number)
teams:getInvites(userId: number, now: number): { number }   -- who invited them
teams:leave(userId: number)                          -- also called when a player leaves the lobby
```

Tests:

- accepting joins the leader's team; a 6th member is refused, even with an invite sent earlier
- an invite works at 30 seconds and not at 31; it can't be used twice or without being sent
- only the leader can invite; nobody can invite themselves or someone already in a team
- when the leader leaves, the next member leads; a team of one is solo again
- leaving the lobby clears invites to and from that player

## Task 3: Match records and request limits

`src/shared/MatchRecords.luau`, `src/shared/RateLimit.luau` and a spec for each. The MemoryStore maps are
passed in, so tests use a fake one.

```lua
type MatchRecord = { teams: { { number } }, claimedBy: string? }
MatchRecords.new(matches, playerMatches, expiry: number, tries: number): MatchRecords
records:create(matchId: string, teams: { { number } }): boolean
records:remember(userId: number, matchId: string): boolean
records:claim(matchId: string, serverId: string): (MatchRecord?, ClaimProblem?)
records:findFor(userId: number): string?             -- the match this player can rejoin
records:close(matchId: string)                       -- removes the record; player entries expire

RateLimit.new(limit: number, seconds: number): RateLimit
limit:allow(userId: number, now: number): boolean
limit:forget(userId: number)
```

Tests:

- a created match can be claimed once; the second claim gets nil
- `findFor` gives the match to its players only, and nil after `close`
- closing an old match doesn't remove a player's entry for a newer one
- a store that fails twice still works on the third try; one that always fails returns false or nil

## Task 4: Lobby server

- `LobbyWorld.luau`: floor, spawn, four pads with signs showing `3/10` and the countdown, closed pads greyed
  out as "Opens later", and a private match pad with a prompt.
- `Pads.luau`: one loop, 4 times a second, that notices players stepping onto a pad.
- `Launcher.luau`: makes the match id, saves the record, sends the players. If saving fails, nobody is sent
  and they are told to try again.
- `src/shared/Teleporter.luau`, used by both places: `Teleporter.send(placeId, players, matchId?, notice?)`
  with retries, including `TeleportInitFailed`. A player who still can't travel stays in the lobby and gets
  the Rejoin card.
- `LobbyRemotes.luau`: requests for invite, answer, leave team, leave queue and rejoin. Each one checks
  types, rate and that the player may do it. The server sends each player one state: team, invites, queue
  and rejoin.
- Rejoin checks the record again when pressed.

## Task 5: Lobby screens

`src/lobby/client/`: team panel with an invite list, invite pop-up, queue bar with Leave, Rejoin card, and
short messages. Big enough to tap on a phone, and clear of the jump button and joystick.

## Task 6: Island match

- `src/island/server/Match/Roster.luau`, `tests/Roster.spec.luau`: who belongs to the match, who is here,
  who is away, and each player's team.

  ```lua
  Roster.new(teams: { { number } }?): Roster         -- nil lets anyone in, for Studio
  roster:arrive(userId: number): boolean             -- false if they don't belong
  roster:leave(userId: number)
  roster:isAway(userId: number): boolean
  roster:getTeam(userId: number): { number }
  ```

  Tests: strangers are refused; leaving makes a player away and arriving again clears it; teams stay the
  same after a rejoin; with no teams, anyone may enter as their own team.
- `src/island/server/Match/init.luau`: replaces the stand-in and keeps `Contracts.Match`. Claims the record,
  sends strangers and stale matches back to the lobby, fires `playerJoined` and `playerAway`, and runs
  `finish`.
- `finish` closes the record first, so nobody can rejoin a finished match, then shows the result and sends
  everyone back. `game:BindToClose` closes the record when the server shuts down.
- `src/island/client/Match/`: Back to lobby button, and result screen. The "End match" test button is gone since
  2026-12-29, because it skipped the real ending. Use "Last typhoon ends".

## Task 7: Owner's setup and testing

**Set up once** (Claude can't do this part):

1. Open a new Baseplate, connect Rojo to the lobby, then **File > Publish to Roblox** as a new experience.
   Keep it private.
2. Open another new Baseplate, connect Rojo to the island, then **File > Publish As**, pick the same
   experience, and choose **Add as a new place**.
3. In the Creator Dashboard, set max players to 60 for the lobby and 40 for the island, and set **Access
   Control for Places** to **Secure within universe only**.
4. Send Claude both place ids. They go in `Config/Places.luau`; publish both places again after that.

**Test in Studio,** which now supports teleports between places:

- a private match alone: reach the island, press End match, return to the lobby
- two players: invite, accept, start a private match together, land on the same island as one team
- one of them leaves and rejoins while the other stays

**Test in the published game,** with at least 2 real players:

- the same three, plus a public queue. For this test only, set the 10 queue to start at 2 players
- everyone leaves, then someone tries to rejoin: they get a message, not an empty island

**Results, 2026-12-25:** the owner reports that everything passed in the published game with two real
players: team invite, traveling together, rejoining, finishing, the public queue (started at 2 players for
the test), and no empty island after everyone left. Not tested: a full queue, more than two players, and
a phone.

## Changes made while building

- **`Island` now loads before `Match`,** because `Match` places players with `Island.getSpawnPoints()`.
- **Teams spawn together.** Each team gets one block of 5 spawn points and solo players are spread out, as
  the Phase 2 plan asks. The island place no longer spawns characters by itself, for the same reason.
- **Dying on the island respawns you after 5 seconds** until Phase 6 decides what dying does.
- **A match record remembers which server claimed it,** so a lost answer from the store doesn't make a
  server refuse its own match.

## Done when

`lune run check` passes and every test in Task 7 works. Then it merges into `main` with the owner's OK.

## Not included

Classes, saved money, the real lobby look, and anything on the island besides flat ground.
