# Project knowledge map

This is the entry point for project context. The repository is the source of truth. Read the map and the short status snapshot, then follow only the domain links needed for the current task or decision.

## Current phase

Building toward the first end-to-end play test, tracked in [roadmap #30](https://github.com/aatrostle/deck-game/issues/30). The owner has now identified a broader party-game direction inspired by Fuzion Frenzy; the jetpack ring race is its first mini-game, and the play modes are still being defined. See [party-game archetype discovery #36](https://github.com/aatrostle/deck-game/issues/36).

See [status](status.md) for verified milestones and current validation gaps.

## Domain knowledge

| Domain | Canonical document | Use when working on |
|---|---|---|
| Game direction | [design.md](design.md) | Overall concept, scope, art direction, game-level constraints |
| Island world concept | [island-concept.md](island-concept.md) | Island layout, geographic composition, landmarks and low-poly art direction |
| Party-game archetype | [gameplay-archetype.md](gameplay-archetype.md) | Experience pillars, play modes, mini-game design space and open design questions |
| Historical game research | [research/party-game-reference-research.md](research/party-game-reference-research.md) | Fuzion Frenzy, Mario Party, Crash Bash, WarioWare, LEGO Party and design takeaways |
| Gameplay architecture | [gameplay-architecture.md](gameplay-architecture.md) | Proposed separation of session, mode orchestration, challenge definitions, runtime and results |
| Lobby and session lifecycle | [challenge-flow.md](challenge-flow.md) | Lobby creation, joining, challenge selection, round transitions, scores, leaving |
| Engine and platform | [engine-requirements.md](engine-requirements.md) | Godot, platforms, performance targets, rendering, cameras, input, world and weather |
| Technical decisions | [decisions.md](decisions.md) | Significant technical choices and their rationale |
| 3D asset pipeline | [asset-pipeline.md](asset-pipeline.md) | Agent-operated modeling, AI generation, formats, validation and storage |
| Terrain prototype | [terrain-prototype.md](terrain-prototype.md) | Terrain3D integration, R16 import, packaging and Steam Deck validation |

## Where to find work

Start at the [roadmap (#30)](https://github.com/aatrostle/deck-game/issues/30), which orders the issues for the current milestone. Everything else is in the open issues.

These documents are intentionally linked rather than copied into this map. Follow links from a domain document when a task crosses into another area. Split a domain into a more focused document when its size or independent change cadence makes that useful; avoid creating files just for the sake of granularity.

## Work tracking

GitHub Issues are the canonical tracker for discovery questions, design tasks, implementation work, bugs and research. Search existing issues before creating new ones. Issues hold actionable questions, discussion, dependencies and acceptance criteria; domain documents hold confirmed knowledge.

- [Open issues](https://github.com/aatrostle/deck-game/issues)
- [Open pull requests](https://github.com/aatrostle/deck-game/pulls)

## Session startup

1. Read [`CLAUDE.md`](../CLAUDE.md) and [`AGENTS.md`](../AGENTS.md) for agent instructions.
2. Read [status](status.md) and check the open issues and pull requests.
3. Identify the next agreed issue or discovery question.
4. Read the relevant domain document(s) and any linked decisions only.
5. Inspect implementation and tests only when needed to establish what is actually implemented.

Do not read every document by default, recreate the full project history in chat, or maintain a second task list in Markdown.
