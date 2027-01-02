# Status

_Last updated: 2027-01-01_

## Where the project is

- The end-to-end loop is built with placeholder screens: menu, lobby for 1-4, split-screen, free flight, a jetpack ring race (boost, bash, ring checkpoints, points), scores and back to the lobby.
- Owner-verified on Steam Deck (build 178): the island renders, the player moves and jumps on it, and the water looks right.
- Owner play test of the loop (PR #32, 2026-12-31): works fine on first testing. Multiple players and frame rate were not tested.

- Owner play test of the ring race (PR #39, 2026-12-31, before bash became a dash): feels good, boost is noticeable but will likely need tuning, checkpoint respawn works.

- The island is about 1 km square with a central mountain, gentler hills, lakes, a river and coves, and the ring race is a 15-ring, 680 m lap ([Issue #40](https://github.com/aatrostle/deck-game/issues/40)). Checked headless and with software rendering only.

- A second mini-game, lake knock-off ([Issue #78](https://github.com/aatrostle/deck-game/issues/78)), is built as a first playable on the lower lake. Checked headless only.

## Next

Multiplayer and frame rate play test on the Deck, then refinement: see the roadmap, Issue #30.

## Not yet verified

- Lake knock-off on the Deck: feel, knockback, warning visibility, split screen and frame rate.
- The reshaped 1 km island on the Deck: looks, water, course feel, clean time and load time.
- The ring race with several players, the dash bash, points and the time limit.
- Split-screen with more than one player on real hardware.
- Reconnect with real controllers. Steam controller identity is not implemented.
- Windows and macOS builds at runtime.
- Steam Deck performance, including four players.
