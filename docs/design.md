# Game design

This document captures high-level game direction. The emerging party-game concept is documented in [gameplay-archetype.md](gameplay-archetype.md), historical references in [party-game research](research/party-game-reference-research.md), and proposed system boundaries in [gameplay-architecture.md](gameplay-architecture.md). The island's composition and visual target are captured in [island concept and art direction](island-concept.md). Engine and platform requirements are maintained separately in [engine-requirements.md](engine-requirements.md). The current lobby/session flow is in [challenge-flow.md](challenge-flow.md).

## Current priority

Get a first end-to-end play test working (menu, lobby, free flight for testing, one challenge, scores, back to lobby), then refine individual details. Owner direction, 2026-12-31. Order and progress: [roadmap (#30)](https://github.com/aatrostle/deck-game/issues/30).

The owner has since identified a broader party-game direction inspired especially by Fuzion Frenzy. Party mode is intended to use the existing authored island/world, with each new run procedurally generating a route through its catalogue of mini-game locations. The selected games contribute points toward an overall winner. Travel between challenges is primarily a presentation transition: the island can rotate/reorient, player icons jog across the terrain along the route, and the camera zooms into the next mini-game. At the start of a run, the party receives one randomly generated shared route and completes every challenge on that route in sequence; players do not choose destinations during the run. A special final boss challenge caps the route and represents beating the world. Research and mode definition should inform the next production challenge rather than assuming the current ring course defines the game's genre. See [party-game archetype discovery (#36)](https://github.com/aatrostle/deck-game/issues/36).

## Overarching experience principle: solo-first, couch co-op by expansion

**Owner-confirmed (2027-01-01):** The game should be fun and meaningfully challenging as a complete solo experience, while making it easy for friends to join through local couch co-op. Solo play is a first-class way to enjoy the game, not a reduced mode, a tutorial, or an afterthought. Adding players should extend the experience naturally rather than be required to make a challenge worthwhile.

Apply this principle across the whole game and its challenge catalogue:
- Design each activity to offer a satisfying solo objective, challenge, and scoring/completion loop wherever its mechanics reasonably allow.
- Extend that same activity to two, three, or four local players through competition, cooperation, shared hazards, or other mechanics that fit its design.
- Solo and multiplayer variants may have different objectives, pacing, hazards, or scoring when needed; do not force identical rules where they make one player count less fun.
- Keep genuinely multiplayer-dependent activities multiplayer-only when a meaningful solo version would compromise the design. Make that an intentional exception, not the default.
- Preserve shared challenge lifecycle, results, and session systems where practical; do not create separate solo and multiplayer game frameworks unnecessarily.
- Treat player-count eligibility as a design constraint, not evidence that a challenge is enjoyable at that player count. Test the actual experience.

The guiding test for a new feature or challenge is: **Is this fun and challenging alone, and does inviting friends make it even better?**

## Current direction

- 3D game targeting Steam Deck first, Windows PC second; macOS is a low-priority future target.
- Local couch co-op for 1–4 players.
- **Emerging genre direction (owner, 2026-12-31):** a multiplayer party game built around a varied collection of short competitive mini-games, inspired by Fuzion Frenzy and similar games. The game should support party mode, individual challenge mode, and a casual lobby experience. Party mode uses the existing authored island/world, which is expected to contain a large catalogue of mini-game locations (roughly 100 was an illustrative example, not a fixed requirement). Each new run procedurally generates a route through those existing locations; players accumulate points across the selected games toward an overall winner. Travel between games is primarily represented through island-map transitions (rotate/reorient, player icons jog along the route, camera zooms into the next location), rather than continuous player-controlled exploration. Route length is configurable, and each run selects a subset of catalogue locations; every selected challenge is mandatory. Each world has its own final boss, configured as a normal challenge with its own scene, controls, rules/objectives, completion condition, and scoring. It is the final challenge in the party run: the party must meet its completion condition to beat the world, and its points contribute to the same cumulative standings. Scoring is currently simple cumulative points, with ties allowed; the boss's specific challenge rules and scoring are defined per world.
- Players form a lobby from the main menu and can choose an activity/experience.
- The lobby/player-session flow and current prototype are described in [challenge-flow.md](challenge-flow.md); the three new play experiences need to be reconciled with that flow.
- The current main island world and stylized, low-poly visual direction inspired by Pilotwings 64 remain part of the project, but their role across a broader mini-game catalogue is open.
- The owner wants the eventual theme to inform and reinforce the mechanics. Final theme, setting, characters, and tone are not yet supplied.
- Initial island environments include exposed daytime terrain, water, vegetation, buildings, roads and paths; no caves or underground areas.
- A player who hits the water crashes. For now they respawn at the starting spot ([#20](https://github.com/aatrostle/deck-game/issues/20)).
- Tentative, not final: in multiplayer a crashed player may be out for the rest of the round; playing solo, a crash may restart the round.
- A free flight mode currently exists as a testing activity.
- The first representative mini-game is the jetpack ring course: simultaneous competition, sequential rings, jetpack boost with reduced turning responsiveness, punches that slow/displace opponents, checkpoint respawns, and points for successful hits and race/course performance. Lives and elimination remain undecided. See [the challenge definition](gameplay-archetype.md#first-representative-challenge-jetpack-ring-course) and [detailed rules](challenges/jetpack-ring-course.md).
- Exact numeric scoring values and handling/punch tuning for the first challenge remain open. Elimination is undecided. Party scoring currently uses simple cumulative points; ties are allowed.

See [engine-requirements.md](engine-requirements.md) for confirmed engine capabilities, platform targets, rendering constraints, input, split-screen, world and weather requirements.
