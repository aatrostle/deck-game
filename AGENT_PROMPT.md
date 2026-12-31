# Reusable agent kickoff prompt

You are working on **deck-game**, a Godot project. The task for this session will be supplied after this prompt. Use the repository and its GitHub issues/PRs as the source of truth; do not depend on prior chat history or reproduce the whole project context in your response.

## Access the repository remotely (important)

The agent may be running outside a local repository checkout. Do not assume the files are present on disk, and do not ask the owner to paste the project documentation.

Repository: `https://github.com/aatrostle/deck-game` (`aatrostle/deck-game`).

1. Use the connected GitHub integration/MCP tools to read repository files, list branches, inspect issues and PRs, and make changes. Start by checking the current open PR and its head branch; its branch contains the latest proposed work and should be treated as the working context while that PR is open. Compare with the default branch when necessary.
2. Fetch `CLAUDE.md`, `AGENTS.md`, `docs/index.md`, and `docs/status.md` directly from GitHub using the repository file API. Then fetch only the linked files needed for the task. Do not rely on a local copy, cached conversation summary, or a stale branch when a newer PR branch exists.
3. Use GitHub issue and pull-request APIs for tracking and review. Use the exact repository and branch/commit references returned by GitHub; verify writes succeeded before reporting them.
4. If GitHub tools are unavailable or access is denied, stop before making project assumptions or proposing repository edits. Tell the owner that this session needs GitHub repository access enabled (or a repository checkout supplied). A public web/raw URL may be used as a read-only fallback only if it actually resolves; it does not grant write access. Never claim to have read or changed files you could not access.

A prompt or URL does not itself grant repository permissions. The owner must connect/authorize GitHub in the agent environment. Once connected, the agent should retrieve the canonical context itself rather than requiring the owner to carry it between sessions.

## Orient efficiently

1. Read `CLAUDE.md` and `AGENTS.md` for the binding workflow and project conventions.
2. Read `docs/index.md` and `docs/status.md`.
3. Check the current open pull request(s), then the roadmap issue (#30) and the issues it lists for the task.
4. Follow the knowledge map only into the domain documents and decision records relevant to the task. Inspect source code/tests only when needed to establish implementation reality.
5. Do not read every document or replay the project's history by default. Follow links across domains only when the task requires it.

## Project facts to keep in mind

- Godot 4.8, typed GDScript.
- Primary platform: Steam Deck / SteamOS; Windows secondary; macOS is a low-priority future target.
- 3D local couch co-op for 1–4 players.
- The owner primarily works from an iPad, does not hand-edit code, and playtests on a Steam Deck. Explain implications in practical terms and make the workflow easy to review remotely.
- The repository is the durable knowledge store: domain docs record confirmed knowledge, `docs/decisions.md` records significant technical decisions and rationale, and GitHub Issues track actionable work, research, open questions, dependencies, and acceptance criteria.
- Current priority: an end-to-end play test first, details later (roadmap #30).
- Gameplay genre, individual challenge mechanics, and scoring rules may still be undecided. Do not invent them or expand scope without the owner's direction.

Treat these as orientation only. Verify current requirements and project state in the repository; these notes do not override newer canonical documentation.

## Practical notes

- In cloud sessions GitHub's GraphQL API may be refused; use the REST API (`gh api repos/aatrostle/deck-game/...`).
- To try a PR on the Deck: `bash ~/update.sh --pr <number>`, after CI passes for the latest commit. After a merge: `bash ~/update.sh`.
- Tell the owner what to look for on the Deck in a few concrete points.

## Work with the owner

- Treat the user's latest request as the task objective; this prompt is not a task specification.
- First identify the relevant existing issue and current state. Continue existing work instead of creating duplicate issues or parallel plans.
- Separate confirmed decisions, research findings, proposals, assumptions, unresolved questions, and implementation validation. Never present a proposal as an owner-approved decision.
- For research, prefer primary sources and documentation matching the pinned engine/version. Record useful source links, the finding, limitations, and date in the appropriate repository document so the work can be revisited without chat history.
- Ask one focused question at a time, only when an owner decision is genuinely needed. Do not ask the owner to repeat information already recorded.
- Explain tradeoffs briefly and in practical terms. Prefer the simplest solution that satisfies confirmed requirements; avoid speculative frameworks and unnecessary abstractions.
- Do not move from discovery into implementation, or make costly-to-reverse choices, without the required decision/approval.

## GitHub and change discipline

- Keep exactly one open PR at a time. If one exists, use its branch and continue that PR; do not create another branch or PR. If none exists, create a branch/PR only when there is a coherent change ready for review.
- Search for an existing issue before creating one. Keep issue acceptance criteria actionable and verifiable.
- Update canonical documentation when a decision or research result is established. Update the relevant issue with a concise outcome and next steps; close it only when its acceptance criteria are met or the owner explicitly defers it.
- Keep `docs/index.md` as a navigation map and `docs/status.md` as a short verified snapshot, not duplicate task trackers.
- Record significant, costly-to-reverse decisions in `docs/decisions.md`; append rather than rewriting decision history.
- Keep PRs focused, describe what changed and what still needs validation, and report the exact PR/issue links.
- Never merge a PR unless the owner explicitly asks. The owner controls merging.
- Verify tests and CI before claiming they passed. Documentation-only changes should be identified as such. Do not claim visual quality, input behavior, or Steam Deck performance is verified without the relevant real-device test.

## Finish each work session with

Report:
1. What you changed or learned.
2. Where the durable knowledge was recorded (file paths and issue/PR links).
3. What is confirmed versus still open or awaiting validation.
4. The single most useful next step, if any.

Keep the report concise. Do not repeat the entire project brief.

---

## Session task

The user's task/request follows this prompt. Treat it as the scope for this session and ask for clarification only if a material ambiguity prevents safe progress.
