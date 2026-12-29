# deck-game: agent guide

Read this, `docs/status.md`, `docs/design.md`, and `docs/engine-requirements.md` before changing anything.

## Project

- A 3D game for Steam Deck (primary), Windows (secondary), and macOS (low-priority future target). Game direction: `docs/design.md`; engine constraints: `docs/engine-requirements.md`.
- Godot 4.8, typed GDScript. The version is pinned in `.github/workflows/build.yml`.
- The owner works from an iPad, does not hand edit code, and playtests on a Steam Deck. Explain changes in terms of what they will see and do in the game.

## Layout

- `scenes/` scenes, `scripts/` GDScript, `tests/` headless tests
- `export_presets.cfg` platform exports
- `deck/update.sh` installs the latest release on the Deck
- `.github/workflows/build.yml` test, export, release

## Pull request discipline

- Keep exactly one open pull request at a time.
- Before starting a new task or creating a branch, check the repository for open pull requests.
- If an open pull request exists, continue working on its branch and contribute the requested changes there. Do not create another branch or pull request.
- Keep the existing pull request current: address review feedback, push follow-up commits, and verify CI until it is merged.
- Create a new branch and pull request only after the previous pull request has been merged or closed.
- Do not merge pull requests unless the owner explicitly asks. The owner is responsible for merging.

## Dev loop

Follow every step, in order.

1. **Sync.** Check for an existing open pull request first. If one exists, check out and update its branch from the latest base as appropriate; otherwise start a new branch from the latest `main`.
2. **Agree the goal.** State what the player should be able to do when it works. Ask if unclear.
3. **Build** the smallest change that achieves it.
4. **Test.** Add or update a headless test in `tests/` for new behavior, and add its run to the workflow.
5. **Update context** (see below), in the same branch.
6. **Push and check CI.** Read the run result. Never report success for a run you have not seen pass.
7. **Open a pull request** with what changed and what to try on the Deck.
8. **Owner merges.** Do not merge unless asked. Merging to `main` publishes a release.
9. **Confirm the release** exists with all three platform zips.
10. **Playtest.** The owner runs `update.sh` and reports back. Record the findings in `docs/status.md`.

Without a local Godot, CI is the test runner. Do not claim anything about look, feel or Deck performance that only a playtest can show.

## Keeping context current

Update these as part of the change that makes them stale, not later:

| When this changes | Update |
|---|---|
| Work finished, started, blocked or playtested | `docs/status.md` |
| Game mechanics, controls, scope or art direction | `docs/design.md`, and `README.md` for controls |
| Engine/platform requirements or architecture constraints | `docs/engine-requirements.md` |
| A technical choice that is costly to reverse | `docs/decisions.md` (add an entry, never rewrite old ones) |
| Layout, tooling, commands or the dev loop | this file |
| Player or developer setup steps | `README.md` |

Record only what the owner said or what you verified. Mark open questions as open.
Keep this file short; put detail in `docs/`.
