# Gameplay archetype

_Status: working synthesis from owner direction and reference research; not a final theme or complete rules specification._

See [party-game reference research](research/party-game-reference-research.md) for historical sources and examples. See [gameplay architecture](gameplay-architecture.md) for proposed system boundaries. The first representative activity is the [jetpack ring course](challenges/jetpack-ring-course.md), defined through Issue #27.

## Core concept

A local multiplayer party game for one to four players, built around a catalogue of short, varied competitive mini-games. Players can gather in a lobby and choose how they want to play: a structured party/tournament experience, an individual challenge, or a casual lobby experience.

The owner's current inspiration is **Fuzion Frenzy**: a collection of varied real-time mini-games wrapped in a multiplayer party experience. The final theme is intentionally undecided; theme should later reinforce and inform the mechanics rather than constrain this research prematurely.

The game is not defined by one activity such as flying or racing. Those are possible mechanics and challenge types within the broader catalogue.

## Experience pillars

1. **Solo-first, couch co-op by expansion (owner-confirmed):** every activity should be a fun, meaningfully challenging solo experience wherever its mechanics allow, and should extend naturally when friends join through local couch co-op. Solo is a first-class experience, not a reduced mode or an afterthought. Multiplayer may add competition, cooperation, shared hazards, or different pacing/objectives; it should make the activity even better without being required to make it worthwhile. Genuinely multiplayer-dependent exceptions are allowed when a satisfying solo version would compromise the design.
2. **Immediate group play:** get one to four local players into an activity with minimal setup and waiting.
3. **Variety:** challenges test different skills and create different kinds of interaction.
4. **Readable rules:** explain the objective, controls, success condition, and failure condition quickly.
5. **Friendly competition:** make wins, losses, close finishes, and funny failures clear and memorable.
6. **Replayability:** support both a quick individual replay and a longer sequence of different games.
7. **Accessible depth:** easy to understand on the first attempt, with enough movement, timing, tactics, or mastery to reward practice.
8. **Consistent session flow:** players and their session context should not be needlessly rebuilt between games.

The solo-first/couch-co-op principle is owner-confirmed. The remaining pillars are design guidance synthesized from the reference research.

## Play experiences / modes

The owner has named three intended experiences. Their exact semantics and UI are not yet settled.

### Party mode

Party mode uses the **existing, persistent island/world** rather than generating a new overworld for every session. The world is authored and built as a larger environment containing a catalogue of mini-game locations (the owner gave roughly 100 locations as an example of the intended scale, not a fixed requirement).

Each new party-mode start procedurally generates a **route or path through that existing catalogue of challenge locations**. The selected route determines which mini-games are played and in what progression. Players travel through the island along the route, compete in the selected mini-games, and accumulate points toward an overall winner.

The procedural element is the session-specific route and challenge selection, not the terrain or the underlying world. This should make playthroughs feel different while allowing the island and its challenge locations to be authored, tested, and improved independently.

Travel between mini-games is primarily a **presentation transition**, not continuous open-world exploration. The owner's visual concept is that the island can rotate/reorient, player icons jog across the terrain along the generated route, and the camera then zooms into the next mini-game location. After a challenge, the presentation can pull back to the island and continue to the next stop.

This means the island map communicates the route and gives the party session a sense of place, while players do not need to manually pilot characters across the island between every activity. The party/lobby does not choose between destinations during a run. At the start, the game randomly selects the route for the whole group; the party then follows that route and completes every challenge on it in sequence. The excitement comes from not knowing which challenges will appear or in what order on a given run. The route is therefore a fixed, shared itinerary once generated, rather than a set of player-voted branches. Do not assume board-game dice/turn movement or continuous free-roaming travel.

A party run is intended to end with a **final boss challenge**. This is a special concluding challenge that serves as the capstone and gives the group a clear sense that they have beaten the world. The boss challenge is part of the overall party experience, after the route's regular challenges.

Regular challenge count is configurable and intentionally not fixed at this stage. A generated route visits a subset of the authored catalogue; the number of stops can be adjusted through configuration. The party completes every regular challenge selected for that route.

The final boss is unique to its world and is configured as a challenge, using the same general challenge model as the other activities: its own scene, controls, rules/objectives, completion condition, and scoring. It is simply the final challenge in that world's party-mode run, not a separate gameplay framework. The party must meet its completion condition to beat the world; its earned points are added to the same cumulative standings as the other challenges. The boss's specific mechanics and scoring rules are defined by that challenge.

Party scoring is currently simple cumulative point accumulation across regular challenges and the boss. Ties are allowed. More elaborate or interesting scoring systems are deliberately deferred; do not invent tie-breakers or bonus systems.

### Individual challenge mode

Select one mini-game and play it directly without committing to a multi-game tournament. This could support practice, repeat attempts, score chasing, or a quick head-to-head session. The owner explicitly wants an individual challenge experience; whether it is solo-only or also allows the current group to play one selected challenge remains open.

### Casual lobby mode

A casual lobby experience is also intended, building on the lobby flow already implemented. The exact distinction between this and individual challenge mode is not yet defined. It may mean an open-ended shared space between selected challenges, a relaxed free-play activity, or simply the existing low-pressure lobby/session flow. Do not assume or implement one interpretation until clarified.

## First representative challenge: jetpack ring course

The owner has selected the existing ring-course prototype as the first representative mini-game, redesigned as a simultaneous competitive jetpack race. Players use the existing jetpack flight, can boost at the cost of turning responsiveness, and can punch opponents to slow and displace them. Players must pass every ring in sequence and finish the course; crashes respawn at the most recently passed ring. Points come from successful punches and race/course performance. Ties are allowed. Lives and elimination remain undecided. The [challenge definition](challenges/jetpack-ring-course.md) records the confirmed rules and open tuning details.

## Mini-game design space

Organize candidate activities by several independent dimensions:

- **Dominant mechanic:** race/traversal, arena/knockback, survival/elimination, precision/timing, collection/control, reaction/memory, team/asymmetric, score attack.
- **Player topology:** free-for-all, 1-vs-3, 2-vs-2, duel, solo score attack, cooperative.
- **Round structure:** single attempt, timed score window, first-to-finish, best-of-N, sequential elimination, last-player-standing, continuous survival.
- **Interaction:** direct player collision, shared hazards, contested objects, parallel independent tasks, teamwork.
- **Skill emphasis:** movement, timing, spatial awareness, precision, reaction, memory, route choice, risk/reward.
- **Elimination behavior:** no elimination, temporary setback, eliminated from current round, or last-player-standing.
- **Duration and intensity:** quick microgame, short round, longer challenge; calm, tense, chaotic.

These tags can help avoid a catalogue where every challenge is effectively the same race with different props.

## Fairness and participation principles (proposed)

- Make the objective and end condition obvious before play begins.
- Keep players active simultaneously when possible.
- Ensure a challenge can produce a clear result for each participating player, including ties or disconnections as explicitly handled cases.
- Avoid leaving eliminated players idle for long periods; consider watchable action or an in-round role where appropriate.
- Ensure a player who is behind still has a reason to keep playing. Avoid comeback mechanics that make earlier performance feel irrelevant.
- Support different player counts without assuming every challenge needs four human players.
- Avoid relying on complex control combinations; the Steam Deck and common gamepads are the target input.
- Make player colors/identities and split-screen presentation consistent.

These are design recommendations, not final rules.

## Relationship to the current project

Confirmed project constraints remain:
- Godot 4.8, typed GDScript.
- One to four local couch players, controller-first.
- Steam Deck is the primary target; Windows is secondary.
- The lobby roster persists across challenge rounds; cumulative session scores currently belong to that lobby/session.
- The current project has a main menu/lobby, free-flight placeholder, one timed ring-course placeholder, a score screen, and a return-to-lobby loop. The owner has playtested the first loop on Steam Deck; multiplayer and performance still need validation.
- The current island/world direction and visual style are not invalidated by this genre shift, but their role should be reconsidered as the catalogue develops.

See [challenge flow](challenge-flow.md) for the current implemented session flow. Its existing score/session behavior is a useful starting point, not proof that tournament scoring rules are final.

## Not decided

- Final theme, setting, characters, tone, and fiction.
- Whether all mini-games use the island world or some use separate compact arenas/scenes.
- Exact meaning and lifecycle of casual lobby mode.
- Whether individual challenge mode is solo, group quick-play, or both.
- Whether the game supports AI opponents and how they fill empty player slots.
- How challenge difficulty scales with player count or skill.
- How eliminated players remain engaged.
- How the first defined mini-game should be tuned and polished for production.
- Long-term content quantity, unlocks, progression, and online play.

Do not treat any of these as settled by the reference games.
