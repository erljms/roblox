# Build plan: Phase 8, Polish

Only the sounds so far (2026-12-29). Tips, touch controls and lighter effects still need a plan.

## Sounds

Every sound runs on the player's own device. The server sends nothing for it.

| File | What it does |
| --- | --- |
| `Config/Sounds` | Every sound: its number on the Creator Store, loudness, speed and reach |
| `shared/Sounds/SoundLevels` | How loud each surrounding sound is at a place and moment. Plain math with tests |
| `client/Sounds/Surroundings` | Waves, birds by day, insects at night, wind on the mountain, rain, rain on a roof, cave, river, waterfall |
| `client/Sounds/FireSounds` | The three closest fires: the shop's, a siga, a burning house |
| `client/Sounds/ActionSounds` | Chopping, mining, picking, things that go into the bag, building, falling pieces |
| `client/Sounds/EventSounds` | Thunder after the flash, landslides, and the small animals and waves from `Island/Life` |

- **Where they are from:** all from ProSoundEffects, the library that Roblox offers for free on its Creator Store.
- **Silence is a warning:** birds and insects stop at the first signs of a typhoon.
- **The siren and the shop's bell** used a sound that may be gone from Roblox. They are recordings now.
- **Not changed:** the storm's wind (`Typhoon/WindVoice`), and Roblox's own footsteps, jumping and swimming.
- **Slow phones:** at most 16 short sounds at the same time, and long sounds that nobody hears are stopped.

## Testing

`tests/Sounds.spec.luau` covers the levels. In Studio, by ear: the beach, the forest by day and at night, the river,
the waterfall, the cave, a siga, chopping and mining, building, a typhoon indoors and outdoors, the siren and the bell.
