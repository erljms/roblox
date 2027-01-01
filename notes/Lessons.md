---
tags:
  - baguio-survival
  - lessons
updated: 2026-12-29
---

# Lessons

What went wrong before, and what to do instead. Back to [[Home]].

## Studio and Rojo

- The lobby and the island are two projects. "The pads show up on the island" or "still no island" means that Studio is
  connected to the other one. Check which project `rojo serve` runs.
- Rojo syncs over what is open in Studio. Connect to the right place, or it is overwritten.
- What players get changes only after publishing. Studio can show new code while the published game is still old.
- Studio can't check match servers, real teleports between published places, or private server ids. Those need the
  published game.
- 2026-12-31: "no landslide" in a test was no bug. The slope below the hills slides only under houses, and mud shows only within
  300 studs of a marked area. Use the **Landslide** place button.
- A script `Life.client.luau` beside a folder `Life` gives two things named `Life`, and `WaitForChild` may find the wrong
  one. Give them different names.
- 2026-12-31: Plants and rocks from `PlantModels` have `CanQuery` off, so no raycast finds them, even solid ones. Swimmers
  couldn't climb the river stones because of it. `Plants.climbable` lists the kinds that raycasts must find.

## Phones

- Test at 667 x 375. New buttons and panels don't fit there by themselves: use `Ui.placeAboveJump`, `Ui.placeAboveDock`,
  `Ui.placeInMiddle` and `TopLabels.makeRoomFor`, which also hides the picture buttons on a phone.
- In the phone emulator, tap while the game loads, or it keeps the computer layout.
- Test buttons make the top row too wide for a phone. That is expected. Press T, or Test on a phone, to
  hide or show them. They start hidden. A new test button must be added to the list in `TestMenu`.
- Whether a screen is touched can change after the start, at least in the phone simulator. Lay out again when it does.
- 2027-01-01: Roblox draws its thumbstick and jump button over our panels, where they catch taps. Turn off
  `GuiService.TouchControlsEnabled` while a big panel is open.
- 2027-01-01: `BillboardGui.DistanceLowerLimit` didn't stop a sign from growing. A `UISizeConstraint` inside it does.
- Never set a `UIScale` from a size on the screen that it changes itself. It repeats without end ("re-entrancy depth exceeded").

## Building pieces and performance

- 2027-01-01: terrain comes in blocks of 4 studs and bulges. Keep it about 4 below a floor made of parts, or grass shows
  through.
- Models that the server cuts or joins are visible while it works. The camera starts near them, so `LoadingScreen` covers it.
- Never a loop per piece or per tree. One loop that takes them in batches.
- 2027-01-01: grass blades came up through the lobby's floor in the published place, 4 studs above the ground. How long they
  are is a setting of each Roblox place, so a clean test place looked fine. Use `Ground` instead of `Grass` under a floor.

## Money and saving

- Test buttons give free money. While `Debug.enabled` is on, saved money must go to a separate test store.
- What travels with a player between places can be faked. The class goes in the match record instead, see [[phase-7]].
- Old servers run for up to 2 hours after an update. Saving must keep fields and classes it doesn't know, or it deletes them.
- The match ends 3 seconds after the last typhoon, and the server can close in between. Whoever won must be known by then.

## Messages between server and players

- 2026-12-29: a RemoteEvent keeps early messages for the first script that connects. A second listener that is faster takes
  them away from the screen that needs them. Listen to `BagData.changed` instead of the "BagState" remote.
