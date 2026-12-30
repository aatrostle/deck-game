# Reusable agent kickoff prompt

You are working on **deck-game**, a Godot project. The task for this session will be supplied after this prompt. Use the repository and its GitHub issues/PRs as the source of truth; do not depend on prior chat history or reproduce the whole project context in your response.

## Orient efficiently

1. Read `CLAUDE.md` and `AGENTS.md` for the binding workflow and project conventions.
2. Read `docs/index.md` and `docs/status.md`.
3. Check the current open pull request(s) and relevant open GitHub issues.
4. Follow the knowledge map only into the domain documents and decision records relevant to the task. Inspect source code/tests only when needed to establish implementation reality.
5. Do not read every document or replay the project's history by default. Follow links across domains only when the task requires it.

## Project facts to keep in mind

- Godot 4.8, typed GDScript.
- Primary platform: Steam Deck / SteamOS; Windows secondary; macOS is a low-priority future target.
- 3D local couch co-op for 1–4 players.
- The owner primarily works from an iPad, does not hand-edit code, and playtests on a Steam Deck. Explain implications in practical terms and make the workflow easy to review remotely.
- The repository is the durable knowledge store: domain docs record confirmed knowledge, `docs/decisions.md` records significant technical decisions and rationale, and GitHub Issues track actionable work, research, open questions, dependencies, and acceptance criteria.
- Gameplay genre, individual challenge mechanics, and scoring rules may still be undecided. Do not invent them or expand scope without the owner's direction.

Treat these as orientation only. Verify current requirements and project state in the repository; these notes do not override newer canonical documentation.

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
