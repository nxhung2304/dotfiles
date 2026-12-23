---
name: issue-docs
description: Save or update the linked doc files for a piece of work under specs/issues/<n>-<slug>/ — choosing only the files the current stage actually needs (issue.md, investigate.md, implement.md, testcases.md, report.md) and reusing files that already exist instead of recreating them. Works for any task (bug, feature, improvement, proposal waiting for approval). Use when the user wants to save, persist, or "ghi lại" a discussion or investigation into specs/issues ("lưu vào specs/issues", "tạo file issue", "ghi vào spec để làm sau", "save this so I can clear the chat"), when another skill (e.g. fix-issue) reaches its scaffold step, or when the user asks to update these files after new findings.
---

# Issue Docs

Persist what a conversation produced into linked files under `specs/issues/`, so the work can be picked up later without the chat. Create only what the current stage needs; reuse what already exists.

## Who triggers it

- **Directly by the user** — the request itself ("lưu vào specs/issues", "ghi lại") is the confirmation. Don't ask again.
- **From another skill** (e.g. `fix-issue` Phase 3) — the calling skill owns any gate before writing. Follow it, then run this skill.

## Step 1 — Find what already exists

Before writing anything, look for existing docs for this work:
- A folder `specs/issues/<n>-*/` or `specs/issues/<slug>/`
- A single-file spec `specs/issues/<n>-*.md` or `specs/issues/<n>.md` (e.g. from `github-issues-to-md`, `feature-discuss`, `generate-issues`)
- Files in that folder that already cover a role below, even under a different name

If more than one candidate matches, ask which one is right before touching anything.

## Step 2 — Decide the folder

- Existing folder → use it.
- Only a single-file spec exists → create the folder next to it, keep the single file where it is, and link to it as the original issue instead of creating `issue.md`.
- Nothing exists:
  - Known issue number → `specs/issues/<n>-<slug>/`
  - No issue yet → `specs/issues/<slug>/`, and say it should be renamed to `<n>-<slug>` once the issue exists.
  - Sub-issue of `specs/issues/<parent>/` → `specs/issues/<parent>/sub-issues/<n>-<slug>/`
- Slug: short, kebab-case, under 10 words. If no clear name comes from the issue or conversation, propose one and confirm.

Match the language and style of a recent folder under `specs/issues/`.

## Step 3 — Pick only the files this stage needs

| File | Create when | Holds |
|---|---|---|
| **issue.md** | There is an original request and no existing issue file covers it | The original request/issue verbatim (user input or `gh issue view <n>`), a status line, and scope decided so far |
| **investigate.md** | Something was actually investigated | Findings labelled **Confirmed** (cite file:line or log), **Unconfirmed**, or **Cannot confirm** (say what's needed); open questions. Bug: symptom, repro, root cause. Feature: current state, constraints, options considered. |
| **implement.md** | A plan exists | The plan, in the format of [plan-format.md](./plan-format.md): a full plan with diagrams when there is a real choice, a short one otherwise. The Code report is added to it later. No verification steps. |
| **testcases.md** | Test cases were discussed, or implementation is about to start | Two checklists: **Auto-generatable tests** (unit, mocks, simulated events) and **Tests required on a real device / environment**, written as a short checklist by default (see below) |
| **report.md** | A report for the leader was finalized in the conversation, or the user asks for the file | The final report as-is. Never draft it here — that's the `report` skill's job. |

For each file:
- **Doesn't exist and is needed** → create it.
- **Already exists** → don't recreate it. Update only the parts the new findings change, and keep everything the user wrote.
- **Not needed yet** → skip it. A later stage (or a later run of this skill) adds it.

### testcases.md — short checklist by default

Match the size of the file to how hard the test is. The tester is a developer who knows the app: do not explain how to start the backend, run the app, sign in or tap through tabs.
- **Default (short checklist)**: one or two lines on how to test, one line on what counts as a pass, then one line per case. About 15 lines in total. No setup section, shared commands, debug switches, per-tap steps or `## Related` section. Example:
  ```
  For each case: change the text size in the phone settings, open the app, scroll through every tab.
  Pass: no cut text, no word split across lines.
  - [ ] 1. iPhone, largest text size
  - [ ] 2. Same as 1, with Bold Text on
  ```
- **Detailed format (below)**: only for a case that cannot be done without it, such as preparing or changing data outside the app, an exact order or timing, or a state that is hard to reach. Use it for that case only and keep the others at one line. Also use it when the user asks for detailed steps or someone who does not know the app will test.
- The Vietnamese copy, sync and "keep the file short" rules below apply to both.
- This wins over the general rule on writing complete steps for a first-time reader.

#### Detailed format

- **Setup** (once per session): what to start, where, which account and test data. One copy-paste command per step, with the expected result right after it.
- **Shared commands**: write each one as its own `###` heading (the name, no extra words) followed by a code block, and refer to it from every step as a link to that heading, e.g. `[Add test request](#add-test-request)`, so a click jumps to the command. Do the same for a translated copy, with the same English names. When cases need to prepare, inspect, or change data outside the app (backend console, database, admin tool, simulator), define each action once, with a bold name, as one self-contained line (includes `cd`, no placeholders to fill in). Prefer acting on "the latest matching record" over asking for an id. Limit them to the test data. Every command that changes shared state (memberships, settings, flags) gets a paired restore command.
- **Each case**: numbered steps. Each step is a command to run (by its bold name) or an action in the app using the exact UI labels. Put the expected result right after the step that produces it. Finish with a check command and the output that means pass.
- Before writing, run the read-only commands once to confirm they work and print what the file says. If a command that changes data was not run, say so in the reply.
- Expected results describe the current code. When a change alters a case, rewrite its expected result in place and mark the case "needs re-run". Do not append a note under the outdated text.
- Layout: one action per line. Number the steps and put each step on its own line; put the expected result on its own indented line directly under the step that produces it; when a step has several expected results, use one bullet per result. Put every command in its own code block, with a bold name above it when it is a shared command. Never join steps with `;` or `→` inside one line (a single `→` between an action and one short result is acceptable only in a table or in one-step setup lines).
- Vietnamese copy: always keep a Vietnamese copy next to the file, named `testcases-vi.md`, so the user can read it whatever language the project writes in. Create it in the same edit as `testcases.md` and keep it in sync (see the rule below). Skip only when `testcases.md` is already written in Vietnamese. Keep commands, code identifiers and UI labels exactly as in the original. Follow the project's rule on translated copies (for example whether git ignores it); if the project has none, leave it uncommitted and say so in the reply.
- If a translated copy of the file exists (e.g. `testcases-<lang>.md`), apply the same change to it in the same edit. When the session may not write where the copy lives (e.g. a worktree-isolated session, copy in the main checkout), write the copy in the worktree's issue folder and give the user one `cp` command to place it. Never leave the two files out of sync without saying so.
- Keep the file short: only what the tester must do now, device cases first. Checks already done (permission checks, captured samples, passing automated tests) go to the spec they belong to, or one line with the run command. Skip this only when the user asks for the full record. Before listing a manual case, check whether an automated test already asserts the same result. If it does, drop the case and point to the test command in one line. If it is only partly covered and the missing part can be asserted in a few lines, add the assertion instead of keeping the case. Keep as manual only what needs the real app, real backend data, a device, or a visual check. Skip when the project has no automated tests.
- Skip the shared-command parts when the tests need no outside data or environment.

## Step 4 — Link the files

- Each file starts with a `## Related` section listing only the other files that **exist** in the set (including an external single-file spec, if that is the original issue).
- When a new file is added to an existing set, add it to the `## Related` section of the files already there.

```
## Related
- [Original issue](./issue.md)
- [Investigation](./investigate.md)
- [Fix direction](./implement.md)
- [Testcases](./testcases.md)
- [Report to leader](./report.md)
```

## Writing rules

- **Short, just enough to act on.** One idea per line, short bullets, steps joined with `→` where natural. Keep steps, observable results, verdicts, decisions. Drop background the code already shows.
- **No duplication.** Each fact lives in one file; other files link to it. Leader-facing wording lives only in report.md.
- **Carry over what was verified, as verified.** Don't upgrade a guess to a fact while summarizing. Keep file:line references out of report.md.
- These rules apply to every later edit too.

## Step 5 — Tell the user

Folder path, then one line per file: created / updated / skipped (and why it was skipped), plus any deviation such as "no issue number yet, rename later".
