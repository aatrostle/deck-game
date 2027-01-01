# deck-game: agent guide

Read this file and `AGENTS.md` for workflow rules. For a fresh agent session, use the reusable [`AGENT_PROMPT.md`](AGENT_PROMPT.md) and append the user's task. Start project context at [`docs/index.md`](docs/index.md); do not read every project document by default.

## Project

- 3D local multiplayer game: Steam Deck (primary), Windows (secondary), macOS (low-priority future target).
- Godot 4.8, typed GDScript. Version is pinned in `.github/workflows/build.yml`.
- The owner works from an iPad, does not hand-edit code, and playtests on a Steam Deck. Explain changes in terms of what they will see and do.

## Context and knowledge model

- The repository is the source of truth; do not rely on chat history or this session prompt as project state.
- `docs/index.md` is the knowledge map and session entry point.
- Read `docs/status.md` for a brief phase/verification snapshot, then follow only the domain links relevant to the current task or next decision.
- Domain documentation owns confirmed requirements and concise context. GitHub Issues own actionable work, unresolved questions, dependencies, discussion and acceptance criteria.
- Do not duplicate full issue descriptions in Markdown. A domain document may list a short open-question summary linked to its issue.
- `docs/decisions.md` records significant, costly-to-reverse technical decisions; append entries, never rewrite history.
- Distinguish confirmed decisions, proposals, assumptions and unresolved questions. Never silently resolve an open question.
- Follow links into other domains only when a decision or task crosses those boundaries. Inspect code/tests when needed to verify implementation; documentation alone does not prove behavior.

## GitHub Issues workflow

- Use GitHub Issues as the canonical work tracker for discovery questions, design tasks, implementation work, bugs and research.
- Before starting work, search for an existing issue. Update and continue an existing issue rather than creating duplicates.
- Create one issue per coherent work item or decision. Group tightly related questions when they share context and acceptance criteria; do not create an issue for every minor sub-question.
- An issue should include: purpose/context, relevant confirmed constraints, the question or work to do, dependencies/related issues, and a clear definition of done or acceptance criteria.
- Link issues to their canonical domain documentation and link domain documentation back to active issues where useful.
- Use the repository's available labels consistently: `question` for discovery, `enhancement` for design/implementation, `bug` for defects, and `documentation` for documentation-only work. Do not assume custom labels exist.
- When a decision is reached, update the relevant domain document and summarize the outcome in the issue. Close the issue only when its acceptance criteria are met or it is explicitly deemed not planned.
- Keep issue updates concise. Do not create parallel task lists in `docs/status.md`.

## Repository layout

- `scenes/` scenes, `scripts/` GDScript, `tests/` headless tests
- `data/` challenge definitions
- `assets/` project art and materials, `tools/` terrain generation, import and dependency setup
- `export_presets.cfg` platform exports
- `deck/update.sh` installs the latest release on the Deck
- `.github/workflows/build.yml` test, export, release

## Pull request discipline

- Before starting work, check the open pull requests.
- Open a separate PR only for independent work: it branches from `main` and does not rely on or edit the same code as another open PR. Keep at most three open.
- Work that builds on an open PR goes on that PR's branch. Do not stack PRs: a Deck test of a PR includes only that branch.
- Only one open PR at a time may edit `docs/status.md`.
- Each PR says whether it needs a Deck test, and what to look for.
- Keep open PRs current, address review feedback, and verify CI.
- Never merge unless the owner explicitly asks. The owner controls merging.

## Dev loop

1. **Orient.** Check open PRs and relevant open issues. Read `CLAUDE.md`, `AGENTS.md`, `docs/index.md`, and `docs/status.md`; then read only relevant domain docs and linked decisions.
2. **Agree.** Identify the issue and intended outcome. If no issue exists for the agreed work, create one before substantial work. Ask one focused question at a time during discovery.
3. **Plan.** State the smallest useful next step and any dependencies. Do not jump from discovery into implementation without agreement.
4. **Build.** Make the smallest change that achieves the agreed goal.
5. **Test.** Add/update headless tests for testable behavior and include their run in CI.
6. **Update knowledge.** Update only canonical domain docs/decisions made stale by the change; update or close the related issue. Keep the knowledge map accurate.
7. **Push and verify.** Check CI results; never claim success without seeing a passing run.
8. **PR.** Describe the change and what the owner should try on the Deck. Write `docs/status.md` as it should read after the merge. Do not merge without the owner asking.
9. **Release/playtest.** After owner merge, verify release assets. The owner playtests via `update.sh`; record meaningful findings and verification status.

Godot and Terrain3D can usually be downloaded from their GitHub releases to run tests and capture screenshots; CI remains the check that counts. A local render without a GPU uses a different renderer than the Deck. Do not claim anything about look, feel or Deck performance that only a real-device playtest can show.

## Documentation conventions

- `docs/status.md` is a small snapshot of project phase and verified milestones/risks, not a task tracker. GitHub Issues and PRs provide live work status.
- Confirmed game direction belongs in `docs/design.md`; engine/platform requirements belong in `docs/engine-requirements.md`; lobby/session flow belongs in `docs/challenge-flow.md`.
- Significant technical decisions belong in `docs/decisions.md`.
- Update `README.md` for player/developer setup and controls.
- Record only what the owner confirmed or what you verified. Keep documents focused and link rather than duplicate.
