# Jetpack ring course

_Status: first representative challenge design confirmed by the owner on 2026-12-31. The values below are proposed first-pass tuning defaults, not validated balance. A first playable version is implemented ([Issue #28](https://github.com/aatrostle/deck-game/issues/28)) but not yet played on a Steam Deck._

This is the first representative mini-game selected under [Issue #27](https://github.com/aatrostle/deck-game/issues/27). It builds on the existing jetpack flight prototype and turns the ring course into a simultaneous, player-versus-player race with direct interference.

## Core objective

Compete against the other players on the same course. Fly through every ring in the required sequence and finish the course as quickly as possible, while avoiding being knocked out of position by opponents.

The challenge is a race, not simply an individual time trial: all participating players are active simultaneously and can affect one another.

## Player mechanics

- **Jetpack flight:** Use the existing jetpack movement as the baseline.
- **Boost (proposed first pass):** A burst lasting **2 seconds**, with approximately **35% more acceleration** and **35% less turning responsiveness** while active. Start with a **5-second cooldown** after the burst. These are tuning starting points, not final balance; make the boost feel like a deliberate commitment to a line rather than a free speed button.
- **Bash (owner decision, 2026-12-31, replaces the short-range punch):** bashing is a dash. The player moves suddenly in the direction they are pointing: left, right, forward or backward (it is a jetpack). A rival in the way is knocked sideways and briefly slowed (initial target: about **20% for 0.8 seconds**), which should cost them time without making recovery impossible. Start with a **1.5-second cooldown**; this and the dash's speed and length are tuning values.
- **Combat inspiration:** The intended feel is arcade brawling during a race, drawing from **Road Rash** and **Road Redemption**: close positioning, choosing when to commit to an attack, and the risk/reward of disrupting a rival while still controlling your own route. Translate that spirit to jetpack flight; do not copy motorcycle-specific weapons, violence, or systems. A bash is primarily a positional/speed disruption, not a health or elimination mechanic.

The numeric values above are initial implementation hypotheses. Tune range, cooldown, knockback, slowdown, and boost handling together in multiplayer playtests. The hit should be readable and consistent across split-screen players.

## How the first version reads these rules

Choices made while implementing, where the rules above leave room. They are not owner decisions; change any of them after playtesting. Values are in `data/ring_course.tres`.

- Boost (R1) raises top speed as well as acceleration by 35%, because acceleration alone would not make a straight line faster. Turning and braking are 35% weaker.
- Bash (X or L1) adds 16 m/s for 0.2 s (about 3 m) along the left stick, relative to the camera. A centred stick dashes forward.
- A dash hits the first rival it comes within 1.5 m of, once. Finished and just-crashed players cannot be hit.
- Players with the same time and the same bash points share a place and its points.
- A crash is touching the water. Hitting terrain is not a crash.
- The course is one 15-ring lap of about 680 m at `Locations/RingCourse`, south-west on the island. Rock walls, the bay, a summit and a canyon make the player climb and dive; seven straight legs are blocked by terrain.
- The time limit is 180 s, provisional and deliberately generous. A scripted pilot that never boosts and stops to climb took about 87 s; that is not a human time.

## Course, world scale, checkpoints, and crashes

- The island/world should be **substantially larger than the current small prototype play area**. The course must occupy only a portion of the world, leaving other regions available for future challenges and exploration/presentation.
- Build a longer, more varied route than the current prototype course. It should traverse a meaningful region of the larger island rather than making the island itself little more than a compact race arena. Use terrain and landmarks to make the route legible.
- Do not interpret this as a requirement to make the course cover the whole island. The world is the larger authored environment; each challenge selects and uses a defined part of it.
- Rings must be passed in sequence; passing a ring advances the player's checkpoint.
- A player who crashes respawns at the most recently passed ring checkpoint, rather than returning to the course start.
- If a player crashes before passing the first ring, the start position is the fallback respawn point.
- A crash does not by itself eliminate a player. The owner has not decided whether the challenge should use lives or elimination.

The exact map dimensions, course route, ring count, and geometry are not established. Existing prototype dimensions and ring placement are not automatically requirements.

## Scoring and results

Use the following **provisional first-pass scoring** so implementation and playtesting have concrete values. The race should be the main source of points; combat should create tactical opportunities and memorable moments, but farming punches must not outweigh finishing well.

| Result | Proposed points |
|---|---:|
| 1st place | 50 |
| 2nd place | 35 |
| 3rd place | 20 |
| 4th place | 10 |
| Complete the full ring sequence and finish | +20 |
| Successful bash | +5 each, capped at 4 scored bashes (20 points maximum) |

For fewer than four players, award the applicable placement values in order. Players who do not finish receive no placement or completion points, but retain any bash points earned. A player can therefore score through combat without finishing, but a finisher should generally have a strong scoring advantage. Revisit this after real multiplayer results; the cap is intended to prevent repetitive attack farming.

A useful per-player challenge result should preserve at least:
- Whether the player completed the full ring sequence.
- Their finish time or unfinished status.
- Their ring/checkpoint progress when the round ends.
- Successful bash count and awarded bash points.
- Their final challenge points.

The challenge reports its per-player results; the session/mode layer can then add the awarded points to cumulative standings. This challenge does not define a universal scoring formula for other mini-games.

If players tie on race finish time, use the final challenge scoreboard (including bash and course-performance points) to determine their standings rather than inventing a separate race tie-breaker. If players are still tied on the final scoreboard, the tie is allowed; do not add sudden death or a hidden tie-breaker.

## Time limit

Do not choose a final timer from the current prototype's short course. First build the larger course and have a human play it.

Suggested calibration:
1. Have a competent human tester complete several runs, learning the route and using boost normally.
2. Record a representative clean completion time (not a crash-heavy run and not an exceptional one-off exploit).
3. Set the initial round limit to approximately **120% of that representative clean time**. This should leave room for combat and a recovery while still making the clock matter.
4. Validate with multiple players; adjust if ordinary crashes make the limit feel impossible or if most rounds end with excessive time remaining.

The 120% multiplier is a starting heuristic, not an owner-approved final timer.

## Elimination

**Unresolved by owner decision.** A limited-life system and elimination are possibilities, but neither is approved. For now, do not assume a player can be eliminated after a set number of crashes or hits. The challenge should remain playable without an elimination rule until this is deliberately designed.

## Open tuning / implementation questions

- Validate proposed boost strength, duration, handling penalty, and cooldown.
- Validate bash range, hit detection, cooldown, displacement, slowdown, and scoring cap.
- Build and playtest a larger island with the course occupying one region rather than the whole map.
- Determine final ring layout/count and calibrate the time limit from human playtests.
- Whether lives/elimination are desirable and how eliminated players would remain engaged.

These are tuning and follow-up design questions; they do not change the confirmed core loop above.

## Reference notes

- **Road Rash:** The original game's manual describes punches, backhands, kicks, weapon grabs, and the tactical trade-off of attacking while maintaining speed. It also distinguishes repeated blows from a well-timed kick that can dramatically disrupt a rival. [Road Rash PlayStation manual, fighting section](https://www.gamesdatabase.org/Media/SYSTEM/Sony_Playstation/Manual/formated/Road_Rash_-_1995_-_Electronic_Arts.pdf#page=14).
- **Road Redemption:** The developer's feature page describes a combat system with grabs, kicks, counters, and critical strikes, while the PlayStation Blog developer interview emphasizes tactical choices, counters, and the environment during high-speed racing. These are inspirations for readable commitment and risk/reward, not a scope requirement to reproduce the full combat system. [Road Redemption official features](https://www.roadredemption.com/?p=604); [PlayStation Blog developer interview](https://blog.playstation.com/?p=205391).

Research-informed interpretation: the useful lesson is not to add a large fighting game inside the race. It is to make a small number of well-timed, directional attacks meaningfully change positioning and race outcomes.
