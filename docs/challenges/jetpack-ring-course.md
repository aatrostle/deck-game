# Jetpack ring course

_Status: first representative challenge design confirmed by the owner on 2026-12-31. This is a gameplay definition, not proof that the current prototype implements these rules._

This is the first representative mini-game selected under [Issue #27](https://github.com/aatrostle/deck-game/issues/27). It builds on the existing jetpack flight prototype and turns the ring course into a simultaneous, player-versus-player race with direct interference.

## Core objective

Compete against the other players on the same course. Fly through every ring in the required sequence and finish the course as quickly as possible, while avoiding being knocked out of position by opponents.

The challenge is a race, not simply an individual time trial: all participating players are active simultaneously and can affect one another.

## Player mechanics

- **Jetpack flight:** Use the existing jetpack movement as the baseline.
- **Boost:** Temporarily accelerate. Boosting trades away some turning responsiveness, making it harder to change direction quickly. The exact handling curve, duration, and recharge/availability rules remain to be tuned.
- **Punch:** Players can punch one another. A successful hit slows the target and displaces them from their intended trajectory. Successful hits award points. Exact hit detection, range, cooldown, and point value remain to be specified during implementation and playtesting.

## Course, checkpoints, and crashes

- Rings must be passed in sequence; passing a ring advances the player's checkpoint.
- A player who crashes respawns at the most recently passed ring checkpoint, rather than returning to the course start.
- If a player crashes before passing the first ring, the start position is the fallback respawn point.
- A crash does not by itself eliminate a player. The owner has not decided whether the challenge should use lives or elimination.

The course's ring count, geometry, and exact time limits are not established by this design. Existing prototype values are not automatically requirements.

## Scoring and results

Scoring has three intended contributors:

1. Points for successfully punching other players.
2. Points for winning the race / finishing ahead of the other players.
3. Credit for completing the full ring sequence and finishing the course.

The relative values, placement schedule, and exact way ring completion contributes to points are not yet numerically defined. Do not carry forward the placeholder scoring formula as an approved rule.

A useful per-player challenge result should preserve at least:
- Whether the player completed the full ring sequence.
- Their finish time or unfinished status.
- Their ring/checkpoint progress when the round ends.
- Successful punch count (or the resulting punch points).
- Their final challenge points.

The challenge reports its per-player results; the session/mode layer can then add the awarded points to cumulative standings. This challenge does not define a universal scoring formula for other mini-games.

If players tie on race finish time, use the final challenge scoreboard (including punch and course-performance points) to determine their standings rather than inventing a separate race tie-breaker. If players are still tied on the final scoreboard, the tie is allowed; do not add sudden death or a hidden tie-breaker.

## Elimination

**Unresolved by owner decision.** A limited-life system and elimination are possibilities, but neither is approved. For now, do not assume a player can be eliminated after a set number of crashes or hits. The challenge should remain playable without an elimination rule until this is deliberately designed.

## Open tuning / implementation questions

- Exact boost strength, duration, handling penalty, and availability.
- Punch range, hit detection, cooldown, displacement, slowdown, and point value.
- Ring/course layout, ring count, and any round time limit.
- Exact points for full completion and race placement, and how ring completion contributes.
- Whether lives/elimination are desirable and how eliminated players would remain engaged.

These are tuning and follow-up design questions; they do not change the confirmed core loop above.
