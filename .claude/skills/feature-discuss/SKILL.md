---
name: feature-discuss
model: claude-opus-5-5
allowed-tools: Read, Grep, Glob, Bash(find:*), Bash(ls:*), Edit, Write, Skill
description: Interactive technical design discussion for a feature, improvement, or proposal before it's ready to implement — explores the codebase, surfaces open questions, compares approaches with trade-offs, and gives a recommendation. Can save the discussion to specs/issues/ at any time without an issue number (save mode, via issue-docs), and writes the pipeline spec file only on an explicit finalize with an issue number. Use when the user wants to think through a feature or design decision, says "feature-discuss", "thảo luận feature", "bàn thiết kế", "lưu lại thảo luận", or wants to "chốt" a discussion into an issue file.
---

# Feature Discuss

This is the **Plan** half of a feature: the user decides from diagrams, Claude writes the code later. Three modes: **discuss** (default), **save** (persist the discussion, no issue number needed), and **finalize** (write the pipeline spec file, needs an issue number).

## Discuss mode

Triggered by `/feature-discuss <feature-name>`, or whenever the user wants to think through a feature, improvement, or design decision that isn't ready to implement yet.

1. Explore the codebase read-only for context relevant to the feature: `CLAUDE.md`, existing models/controllers/views for similar features, and project docs such as `specs/ERD.md`, `specs/story.md`, `specs/architecture*.md` — only those that exist.
2. Grill the user in **rounds** over a **design tree**: every decision branches into the decisions that hang off it. The **frontier** is every decision whose prerequisites are already settled, i.e. the questions you can ask now without guessing at answers you haven't heard. Ask the whole frontier in one round, then wait for the answers before the next round.
   - Number each question, give it a short title, and put your recommended answer under it. Word each question so "yes" accepts the recommendation:
     ```
     ❓ **Q1** - **<title>**: <question, with options if any>

     ➡️ <recommended answer>
     ```
   - A question whose answer depends on another question still open in this round belongs to a later round.
   - Each answered round reshapes the tree: recompute the frontier and ask the next round.
   - Finding facts is your job, never the user's: answer from the codebase whatever it can answer. Decisions are the user's: put each to them and wait.
   - The discussion is done when the frontier is empty (every branch visited, nothing silently assumed). Don't move to save or finalize until the user confirms you share the same understanding.
3. When a real choice exists, put it in a plan file instead of describing it in chat. Read `~/.claude/skills/issue-docs/plan-format.md` first: it defines what counts as a real choice, the diagrams and the sections.
   - Write `specs/issues/<slug>/implement.md` (reuse the existing folder for this work if there is one) with Overview and Questions, all open real choices of this round together. Use the same `Q<n>` numbers in chat.
   - Run the `risk-issue` skill on that file, then draw the risks it returns into the Risks section.
   - In chat give only the file path, one line per question with the recommended option, and how to open it: Markdown Preview, Cmd+Shift+V in Orca. Then wait.
   - The user answers in chat ("Q1 A") or with notes on the preview. Update the file as plan-format.md says, then ask the next round if answers opened new choices.
   - No real choice: give the short plan in chat and write no file.
   - The structured completeness checklist runs later, before finalize.
4. Push back when an assumption looks wrong instead of just agreeing. Iterate conversationally as long as needed.

In this mode the plan file from step 3 is the **only** thing you may create or edit under `specs/`. Never touch `specs/story.md`, `specs/Roadmap.md` or a pipeline spec file.

## Save mode

Enter on an explicit save request: "lưu lại", "ghi vào specs", "save this", `/feature-discuss save`, or the user wanting to clear the chat and continue later. No issue number needed.

1. Invoke the `issue-docs` skill and hand it what the discussion produced:
   - **investigate.md** ← current state found in the code (Confirmed/Unconfirmed, with file:line), constraints, options considered and why each was kept or dropped, open questions.
   - **implement.md** ← the plan. Already there when discuss mode wrote it: only bring it up to date. Otherwise write it only if an approach was chosen.
   - **testcases.md** ← test cases, only if discussed.
   - **report.md** ← the leader-facing report/estimate, only if one was finalized in the conversation.
2. `issue-docs` picks the folder (`specs/issues/<slug>/` when there's no number yet), creates only the files needed, and reuses existing ones.
3. Saving is not finalizing: don't create the pipeline spec file in this mode.

## Finalize mode

Enter this only on an **explicit** finalize signal:
- `/feature-discuss finalize #<number>`, or
- an unambiguous sentence naming both the decision and an issue number (e.g. "chốt phương án này, issue #12")

A soft "ok sounds good" / "được đó" mid-discussion is NOT a finalize signal — keep discussing. If the signal is ambiguous, confirm first: "Bạn có chắc muốn chốt và ghi vào `specs/issues/<number>-<slug>.md`?" — don't write until confirmed.

If the plan file still has an open question (a `:::ask` box), don't finalize: name the open questions and ask for the answers first.

### Completeness checklist (run before writing anything)

Explore the codebase first and answer from code whatever it can answer (models/schemas, test data such as fixtures/factories/seeds/mocks, related tests, project conventions file, dependency manifest) — only ask about what code can't determine. Skip any question the discussion already decided.

Ask in rounds (same format as discuss mode step 2): put every checklist question whose prerequisites are settled into one round, each with a recommended answer. For each element the feature contains, cover:

- **State / status field (enum, finite set)**: valid values and their integer/string representation; default value and whether it matches the happy-path creation flow; which transitions are automatic (system) vs manual (user/admin); which states are terminal; test data — one variant per non-default state (fixtures/factories/mocks/seeds per stack).
- **Authentication / session**: should non-active statuses block access *(recommend: yes)*; what message/response blocked actors see; overlap with an existing auth mechanism.
- **Soft / logical delete**: does a `deleted`/`archived`/`inactive` state overlap with a soft-delete mechanism or serve a different purpose; can a record be restored after logical delete, and by whom. Adapt to the stack (e.g. Rails `paranoia`/`discard`, Flutter flag field in local DB, Node `deletedAt`).
- **Association / relationship**: on parent delete — restrict, cascade or nullify; nullable or required. Adapt terminology to the stack (foreign keys, embedded documents, nested objects/ID references).
- **Validation / constraint**: which layer — data store, domain/model, API/controller, UI *(recommend: data store + domain as safety net, UI for UX)*; error response on failure.
- **CRUD / resource actions** — for every action:
  - List/Index: scoped to the current actor or global; filtering/search/sorting fields; pagination and default page size.
  - Read/Show: any authenticated actor, or only owned/related records.
  - Create: who may create (any authenticated actor, role, system only); uniqueness rules beyond a data-store index; initial state.
  - Update: own vs others' records; fields immutable after creation; blank credential/secret field on update — cleared or ignored *(recommend: ignore blank)*.
  - Delete: hard, logical or soft; self-delete *(recommend: block — treat as a distinct flow with confirmation, sign-out, notification)*; can a lower-privilege actor delete a higher-privilege one; what happens to child records (cascade, restrict, nullify).
  - Per mutation action: is there any actor who should be blocked even though they pass the basic auth check.
- **Actor acting on their own record**: for every action that targets a resource by ID, what happens when the ID resolves to the current actor's own record; flag self-targeting that is unexpected, dangerous or nonsensical.

Then check for contradictions and surface the most important one first as *"X says A but Y implies B — which is correct?"*:
- persistence default ≠ test data default with no documented reason
- state values inconsistent with project convention
- validation at domain layer with no data-store constraint (or vice versa)
- state transitions that don't match the stated business rules
- delete behavior (hard/logical/soft) inconsistent with an existing state field or soft-delete mechanism

The answers feed the spec written below: every decision with its rationale → `Key Decisions`; confirmed behavior → `Flow Diagram` (state transitions or request/action flow); test-data variants for all confirmed states → snippets; gotchas, deferred decisions, dependency gaps → notes. Status, Metadata and GitHub Issue number stay untouched.

### Steps

1. Resolve `<number>` from the signal; derive `<slug>` from the feature name (English, lowercase, spaces → `-`) — same convention `generate-issues` uses.
2. Look for `specs/issues/<number>-<slug>.md`. If a same-numbered file exists under a different slug, confirm with the user it's the right file before touching it.
3. **File doesn't exist** — create it following this project's existing issue format (check a recent file under `specs/issues/` for exact section order): `Status`, `Metadata`, `Description`, `Acceptance Criteria`, `Implementation Checklist`, plus `User Flow`/`Wireframe` (UI features) or `Flow Diagram` (non-UI), and `Key Decisions`. Fill in what the discussion actually produced; leave `Acceptance Criteria`/`Implementation Checklist` skeletal if the discussion didn't cover that depth — `generate-issues` owns fleshing those out.
4. **File exists** — don't overwrite wholesale. Update only the sections the discussion resolved (e.g. rewrite a paragraph in `Description`, add/replace a bullet in `Key Decisions`) in place. Never touch unrelated sections.
5. Append one line to a `## Decision Log` section at the bottom (create it if missing): `<date>: <one-line decision> — see <section> above`. Never edit or remove prior entries in this log.
6. **A saved folder exists** for this work (from discuss or save mode, e.g. `specs/issues/<slug>/`):
   - Rename it to `specs/issues/<number>-<slug>/`.
   - Add a link to the folder in the spec file (under `Key Decisions` or a `Related` line), and invoke `issue-docs` to link the folder's files back to the spec file as the original issue.
   - Keep the spec file to what to build; leave findings, diagrams, risks and rejected options in the folder and link to them instead of copying.
   - In the plan file, replace Steps with a link to the spec's `Implementation Checklist`.
7. Report back: file created or updated, which sections changed, and whether a saved folder was renamed and linked.

## Boundaries

- Doesn't create GitHub issues directly — use `md-to-github-issues` to sync an existing `specs/issues/` file to GitHub.
- Never checks off or edits `Acceptance Criteria`/`Implementation Checklist` items for work that isn't actually implemented yet.
- Doesn't write the leader report itself — use `report` for that, then save it via save mode.
