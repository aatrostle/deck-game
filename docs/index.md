# Project knowledge map

This is the entry point for project context. The repository is the source of truth. Read the map and the short status snapshot, then follow only the domain links needed for the current task or decision.

## Current phase

Engine architecture discovery and first terrain integration prototype. Gameplay genre, core challenge loop, challenge mechanics and scoring rules are intentionally not being designed in this phase unless the owner explicitly changes scope.

See [status](status.md) for verified milestones and current validation gaps.

## Domain knowledge

| Domain | Canonical document | Use when working on |
|---|---|---|
| Game direction | [design.md](design.md) | Overall concept, scope, art direction, game-level constraints |
| Lobby and session lifecycle | [challenge-flow.md](challenge-flow.md) | Lobby creation, joining, challenge selection, round transitions, scores, leaving |
| Engine and platform | [engine-requirements.md](engine-requirements.md) | Godot, platforms, performance targets, rendering, cameras, input, world and weather |
| Technical decisions | [decisions.md](decisions.md) | Significant choices and their rationale |
| 3D asset pipeline | [asset-pipeline.md](asset-pipeline.md) | Agent-operated modeling, AI generation, formats, validation and storage |
| Terrain prototype | [terrain-prototype.md](terrain-prototype.md) | Terrain3D integration, R16 import, packaging and Steam Deck validation |

## Active discovery and validation issues

- [#7 Player input and device assignment](https://github.com/aatrostle/deck-game/issues/7)
- [#8 Three- and four-player split-screen layouts](https://github.com/aatrostle/deck-game/issues/8)
- [#9 Island, challenge, and world-loading architecture](https://github.com/aatrostle/deck-game/issues/9)
- [#10 Environment and per-challenge weather](https://github.com/aatrostle/deck-game/issues/10)
- [#11 Four-player Steam Deck rendering benchmark](https://github.com/aatrostle/deck-game/issues/11)
- [#14 Terrain3D integration and Steam Deck prototype](https://github.com/aatrostle/deck-game/issues/14)

These documents are intentionally linked rather than copied into this map. Follow links from a domain document when a task crosses into another area. Split a domain into a more focused document when its size or independent change cadence makes that useful; avoid creating files just for the sake of granularity.

## Work tracking

GitHub Issues are the canonical tracker for discovery questions, design tasks, implementation work, bugs and research. Search existing issues before creating a new one. Issues hold actionable questions, discussion, dependencies and acceptance criteria; domain documents hold confirmed knowledge.

- [Open issues](https://github.com/aatrostle/deck-game/issues)
- [Open pull requests](https://github.com/aatrostle/deck-game/pulls)

## Session startup

1. Read [`CLAUDE.md`](../CLAUDE.md) and [`AGENTS.md`](../AGENTS.md) for workflow instructions.
2. Read [status](status.md) and check the open issues and pull requests.
3. Identify the next agreed issue or discovery question.
4. Read the relevant domain document(s) and any linked decisions only.
5. Inspect implementation and tests only when needed to establish what is actually implemented.

Do not read every document by default, recreate the full project history in chat, or maintain a second task list in Markdown.
