# Lobby look: wood and paper in a covered court

Approved by the owner on 2027-01-01, from drawings. Only looks and places change. Queues, teams, prices, saving and
the messages between server and client stay the same.

## Why

The lobby was a flat brown field with gray pads and text buttons. It is the first thing a player sees, so it should look
like the game: people waiting in an evacuation center while a typhoon comes.

## Approaches

- **By code, with a style file for the lobby only (chosen).** Saved in the repo, and the island's buttons don't change.
- By hand in Studio: not saved in this repo.
- New colors in `Ui`: would also change the island, which the brother restyles, and would still be text lists.

## The place (`src/lobby/server/World`)

| File | What |
| --- | --- |
| `shared/Lobby/CourtPlan` | Sizes and places as plain numbers, with tests. The rain uses them too |
| `Parts` | Makes one part |
| `Court` | Floor, lines, roof, posts, rings, bleachers, lamps, invisible walls |
| `Camp` | Tents, relief boxes, mats, water, banner |
| `Outside` | Hills, grass, pine trees, sky |
| `Signs` | The circle and paper sign of each queue |

Rain falls only around the roof and runs on the client (`client/Rain`).

## The screen (`src/lobby/client`)

| File | What |
| --- | --- |
| `Paper` | Wood and paper panels, buttons and the opening animation |
| `LobbyLayout` | How many class cards fit, with tests |
| `Corners` | Team, saved money and class |
| `LobbyDock` | The Team and Classes picture buttons |
| `Cards`, `TeamPanel`, `ClassPanel` | The same jobs as before, in the new look |
| `TestButton` | Free money, hidden until T is pressed |

Our calls: team and money are in the top bar, because Roblox's chat and player list cover those corners. On a phone the
jump button is at the lower right, so the class shows on the Classes button instead. Pictures are emoji, as on the island,
so nothing has to be uploaded.

## Testing

`lune run check`, then Studio at computer size and at 667 x 375: every pad, both panels, buying and choosing a class, and
no red text in Output.
