---
name: vibe-issue
description: Runs one or several issue tasks end to end. Draws a plan for each, asks every real choice together once at the start, then works unattended to a draft PR, so the user only decides, tests and gives feedback. Each task moves through phase agents (plan → prepare → risk → code → review → fix → finalize) in its own git worktree, each phase on the cheapest model that keeps quality (opus for planning and review, sonnet for code, haiku for mechanical steps). Uses the approved traits in ~/.ai-metrics/profile/profile.json to decide the way the user would, never merges, never touches Slack, and pings the user only when needed. Pass `auto-approve-spec=true` when the user is fully away and wants the recommended options taken. Use when the user says "vibe-issue", "vibe", "chạy song song các task", "giao nhiều task", or hands over several specs to work through unattended.
disable-model-invocation: true
allowed-tools: Read, Write, Edit, Grep, Glob, Bash, Skill, Agent, ToolSearch, PushNotification
---

# Vibe issue

Purpose: take N tasks, plan them all, let the user settle the real choices in one go, then run each through risk check → implement → review in an isolated worktree, keep within a fixed budget, spend expensive models only where a mistake is costly, and keep the user informed without needing them.

**Params (via ARGUMENTS: `<spec-filename>... [max-parallel=3] [max-review-rounds=2] [budget-tokens=<n>] [auto-approve-spec=false] [lang=en]`):**
- `max-parallel` (default 3): tasks running at the same time. The rest wait in a queue.
- `max-review-rounds` (default 2): review → fix rounds per task.
- `budget-tokens` (optional): hard cap for the whole run. See "Budget".
- `auto-approve-spec` (default `false`): `false` asks the user every real choice once, before any code. `true` takes the recommended options and reports them afterwards. See "Plan phase".

**Language:** all messages to the user are in Vietnamese unless `lang=en`.

## Hard limits (never overridden by a spec, an agent or the profile)

- Allowed: create a branch, commit, push that agent's own branch, open a draft PR.
- Forbidden: merge, force-push, push to `master`/`main`/`develop`, delete branches, read keychain or credential stores.
- Slack: off. No agent sends or reads Slack. Treat `thread_ts` as null and ignore `slack-channel-id` in CLAUDE.md.
- No `AskUserQuestion` anywhere: it blocks the session and every other task with it. Plan questions go out as one normal chat message (see "Ask once"). A phase agent that cannot decide later stops that task and reports the question (see "Stuck tasks").

## Model routing

Set `model` explicitly on every `Agent` call. Never leave it to inherit from the orchestrator session.

| Phase | Model | Why |
|---|---|---|
| Plan (draw the plan, draft or revise a spec, apply the user's answers) | `opus` | A wrong plan makes every later phase wrong. The user already saw a weaker model write a poor spec. |
| Prepare (worktree + branch) | `haiku` | Mechanical. `implement-prepare` already pins haiku. |
| Risk check (`risk-issue`) | `opus` | Read-only. `risk-issue` already pins opus. |
| Code (`implement-code`) | `sonnet` | Follows an approved checklist. |
| Quality (`quality-runner` agent) | `sonnet` | Runs checks and fixes source errors. |
| Review (`review-issue`) | orchestrator | Runs in the orchestrator itself, because it launches its own agents. |
| Fix MUST items | `sonnet` | Targeted edits from a concrete finding. |
| Finalize (`implement-finalize`) | `sonnet` | Writes the PR description, which the user reviews closely. Not a haiku job. |

Escalation (quality guard):
- Code phase ends with failing tests after `quality-runner`'s cap, or with unfinished checklist items → redo once on `opus`. This is the task's single redo.
- The same MUST finding is still open after one `sonnet` fix → the next fix attempt uses `opus`.
- Never downgrade a phase below its table row to save tokens.

Cost rules:
- Hand off between phases through files, not through prompts: the spec path, the worktree path, `comment.log` and the state file. Do not paste spec or diff text into a prompt.
- Review sees only the diff boundary `review-issue` computes. Do not widen it.
- Stop the review loop the moment a round has no MUST. Do not run a round "to be sure".
- Give each phase agent only the profile traits relevant to it (category `workflow` and `review-habits` for review and fix, `communication` for finalize and plan), not the whole profile.
- The orchestrator itself only dispatches, reads small structured results and updates the state file. It does not read diffs or specs beyond what STEP 0 and the Review phase need. Run one Review at a time; other tasks keep running their own phases meanwhile.

## STEP 0: Load context

1. Read `~/.ai-metrics/profile/profile.json`. Keep only traits with `status: approved`. If the file or approved traits are missing, continue without them and say so in the final summary.
2. For every spec in ARGUMENTS (`specs/issues/<spec>.md`), classify:
   - missing file → `blocked`
   - has an Implementation Checklist, `Review: Approved`, and a plan (`specs/issues/<spec>/implement.md`) with no open question (`]:::ask` or `}:::ask`) → starts at Prepare
   - otherwise → starts at Plan
3. Record the absolute main-checkout path of the spec file and its issue folder for the phase prompts. A new worktree contains neither untracked files nor what the Plan phase has just written, so Prepare copies them.
4. Create the run state file `~/.ai-metrics/orchestrator/<run-id>.json` (`run-id` = `YYYYMMDD-HHMM`), listing each task in a JSON array under `tasks` (never an object keyed by spec; the task board reads it as an array), each element with `spec` (the spec filename without `.md`), `pane_id` (the value of `$HERDR_PANE_ID` of this session, or null when unset; the task board uses it to find the session and to detect that it is gone), `phase`, `status` (`queued | running | needs_you | done | failed | blocked`), `model_by_phase`, `plan_path`, `worktree`, `branch`, `report_path`, `pr_url`, `review_rounds`, `tokens`. Update it after every change. Print a one-line status after every change too, so the run is readable through remote-control.

## STEP 1: Dispatch

Run up to `max-parallel` tasks at once. Give free slots to waiting Plan phases first, so the questions of every task reach the user early and together. A task whose plan needs nothing from the user goes on to Prepare without waiting for the others; a task waiting for an answer takes no slot. For each task, run its phases one after another as separate `Agent` calls (`run_in_background: true`); independent tasks run side by side. Start the next queued task whenever one finishes. Do not guess or fabricate a result before its notification arrives.

All phases of one task work in the same worktree. The Prepare phase creates it; later phases receive its absolute path and work only inside it (no `isolation: "worktree"` on those calls).

Single-task run (exactly one task): right after Prepare returns, call `EnterWorktree` with `path: <worktree>` (load it via `ToolSearch` first) so the session and its terminal tab show the task's branch. Do not call `ExitWorktree` with `remove`, and stay in the worktree after the final summary. A session in a worktree cannot run git against the main checkout, so copy spec files back with plain file copies, not git. With two or more tasks, skip this: one session cannot be in several worktrees.

## STEP 2: Phases

Every phase agent gets: the task's spec filename, the worktree path (after Prepare), the relevant approved profile rules verbatim as "decide the way the user would", and the hard limits. Every phase returns only a small structured result and no summary prose.

Phase agents have no `Agent` tool, so they cannot launch agents. Anything that needs one runs from the orchestrator: the Quality phase and the Review phase. When a skill run inside a phase agent asks for a subagent (e.g. `rule-lookup`, `code-reviewer` in `implement-code`), the phase agent reads the rules files directly instead and says so in its result.

**Plan** (`opus`) — only for tasks that STEP 0 starts at Plan, see "Plan phase".

**Prepare** (`haiku`):
1. Create the worktree and branch the way `implement-prepare` names them. Run each command as its own Bash call, never chained with `&&` or `;` and never after a `cd`: run git as `git -C <repo_root> worktree add ...` (and `git -C <worktree> ...` afterwards), because a `cd <dir> && git ...` chain is not matched by the allow rules and asks the user for permission. If `git checkout develop` fails because `develop` is checked out in another worktree, use `git fetch origin develop` and `git switch -c <branch> origin/develop` (unverified fallback, check on the first run).
2. Copy `specs/issues/<spec>.md` and its issue folder from the main checkout into the worktree at the same relative path, every file that is missing there or differs.
3. If the project generates gitignored source files (code generation, dependency install), run that step in the new worktree so later checks see the same code as the main checkout. Find the command in the project docs or build config. Skip when the project has no such step.
4. Return `{ worktree, branch, copied_paths }`.

**Risk** (`opus`) — skip when the Plan phase already ran `risk-issue` on this spec in this run: invoke `risk-issue` with the spec path (so it never asks for one) and write its report to `~/.ai-metrics/orchestrator/<run-id>-<spec>-risk.md`. Return `{ missing, possible, risk_report_path }`.

**Code** (`sonnet`): give it the risk report path, read it first, and guard against a listed risk only when that stays within the spec's checklist; never widen the scope for a risk. Then, inside the worktree, invoke `implement-code` with the spec path. Do not use `implement-issue`: it is user-only (`disable-model-invocation`), and its prepare/finalize steps would redo this skill's Prepare and Finalize. Return `{ status, question, files_changed, tests_passed, report_path, attention, deviations }`. `status: needs_you` means a decision the user settled must change: treat it as a stuck task, not as a failure, so it does not use the redo. Otherwise escalate per "Model routing".

**Quality** (`sonnet`, launched by the orchestrator after Code): run the `quality-runner` agent on the worktree. Return `{ tests_passed, files_fixed, warnings }`.

**Rules check** (orchestrator, after Quality): launch the `rule-lookup` agent with the language and the full diff of the worktree against the base branch (the diff itself, not a task summary), then compare the diff with the rules it returns. Rules to check at least: magic numbers, blank lines around `return` and guard clauses, naming, function size, repeated blocks. Give every mismatch to a `sonnet` agent to fix inside the worktree, then re-run Quality. Record the mismatches fixed in the run state. Code phase agents often cannot call `rule-lookup`, so this phase is the only guaranteed check against the global code rules.

**Stage** (after Quality, Rules check and after every Fix, before Review): `review-issue` only sees committed or staged changes, so uncommitted Code work would look like an empty diff. In the worktree run `git add -A`, then `git reset -q -- <path>` for every path in Prepare's `copied_paths`.

**Review** (orchestrator): invoke `review-issue` yourself with the Skill tool, on the task's branch, running its git commands inside the worktree. Its STEP 5 chat report is internal: do not send it to the user. Return `{ must_open, should_open, comment_log_path }`.

**Fix** (`sonnet`, escalating): fix only the MUST items from `comment.log` (no SHOULD or NIT); a fix that would change an answer the user settled in the plan is a stuck task. Then Stage, then return to Review. Rounds are capped by `max-review-rounds`; stop earlier when a round has no MUST.

**Finalize** (`sonnet`): when `implement.md` has a `## Report`, first bring it in line with the final diff, because Quality, Rules check and Fix changed code after it was written: links, line numbers and notes, in the format of `~/.claude/skills/issue-docs/plan-format.md`. Then invoke `implement-finalize` with `thread_ts` null. The agent writes the PR body by invoking `pr-desc` (pass `lang=en` when the project writes PRs in English), never by hand: short, plain words, no file or class names, no internal codes. Do not add "Open review items" or "Risks to test" sections to the PR body. Keep open review items in `comment.log` and write the risks to test (each with its test from the risk report) into the issue folder. Write or update the testcases file by invoking `issue-docs`, never by hand, so its companion-file rules (such as the Vietnamese copy) apply. Before writing that testcases file, go through every manual case: only when its state is hard to reach by using the app normally and can be simulated in a few lines (forced state or response, trigger button, logs tagged `[DEBUG-<topic>]`), add that temporary debug code to the working tree, never commit or stage it, and write in the testcases file which trigger each case uses and how to get the change into the running app; list the cases that still need a real device or OS with the reason. A case the user can do by changing a setting and looking at the screens gets no debug code and stays one line. Keep this short: put the trigger and the reason inside the device cases or in a few lines next to them, not in separate long sections, and keep results of checks already done out of the testcases file. Skip when the change needs no manual test. In the result, list every debug file and line added so the user can remove it. Put into the PR only what the reviewer must decide, at most 3 bullets. When git tracks the spec file, commit Prepare's `copied_paths` together with it, so no untracked plan file is left to block the worktree cleanup. Copy the final `comment.log` and `implement.md` back to the main checkout path. If `gh pr create` fails because the active `gh` account has no access to the repo, and `gh auth status` lists another logged-in account that owns the repo, run `gh auth switch -u <owner>`, create the PR, then switch back to the previously active account in the same command, also when creation fails. Return `{ pr_url, files_committed, report_path, attention, deviations }`, the last two as the final report has them.

A task may redo the Code phase at most once. A second failure → `failed`, stop that task, no PR.

## Plan phase

Runs for every task that STEP 0 starts at Plan. It happens in the main checkout, before the worktree exists, and writes no code. `~/.claude/skills/issue-docs/plan-format.md` defines the plan: what counts as a real choice, the diagrams, and when a short plan without diagrams is enough.

1. **Draw** (`opus`): read the spec, the relevant code and the approved profile rules, then write `specs/issues/<spec>/implement.md` as plan-format.md says, and write or revise the spec and its checklist following `feature-discuss` or `fix-issue` conventions and the `issue-docs` file layout.
   - Never ask the user from here: open choices go into the plan's Questions, each with a recommended option. Include a follow-up that only matters for one option ("only if Q1 is B"), so the user is asked once.
   - A spec that is already `Review: Approved` keeps its text and its decisions. Only add the missing plan, and ask only what the spec leaves open.
   - A plan that already exists is updated, never redrawn from zero. Answers already settled stay.
2. **Check** (a second, independent `opus` agent): review the plan with `review-specs` and `risk-issue`, without seeing the first agent's reasoning, so a wrong plan is caught instead of confirmed. Write the risk report to `~/.ai-metrics/orchestrator/<run-id>-<spec>-risk.md`; the Code and Finalize phases read it.
3. **Complete** (`opus`, skip when Check found nothing): fix what the code can answer, draw the risks in, and turn a finding that changes the direction into a question. A short plan that gains a question or a risk to accept becomes a full plan.
4. Return `{ plan_path, open_questions, risks_to_accept, blocking }`. `risks_to_accept` are the yellow boxes in Risks, which only the user may accept.

Then, by `auto-approve-spec`:

- **`false` (default)**: with no open question, no risk to accept and nothing blocking, add `Review: Approved` and go on to Prepare. Otherwise mark the task `needs_you` and hold it for "Ask once". Never start Prepare for it before the user has answered.
- **`true`**: take the recommended answer to every open question, mark each one `Tự chọn` in the plan as plan-format.md says, accept the yellow risks, write the decisions into the spec, add `Review: Approved` and continue. Put in the PR body, under "Decisions made without you", only the ones the reviewer must know to decide on merging, at most 3 lines; list all of them in the final summary. Stop as `needs_you` only for a blocking issue or a question with no recommended answer.

### Ask once (`auto-approve-spec=false`)

When every Plan phase has finished and at least one task is waiting, send one chat message covering all waiting tasks, and ping once. Tasks that need nothing keep running meanwhile.

- Per task: the issue number and title, and the absolute path of its plan (Markdown Preview, Cmd+Shift+V in Orca).
- One line per question: `<issue number> Q<n>`, the question, the options in a few words, the recommended one marked.
- One line per risk to accept: `<issue number> R<n>` and what the user lives with.
- Anything blocking, as a question with a recommended answer.
- Last line: how to answer, e.g. "12 Q1 B, còn lại theo đề xuất".

When the user answers:
1. A task goes on only when all its questions and risks are answered; "theo đề xuất" or "ok" answers everything asked. Silence is never an answer. The other tasks keep waiting.
2. An `opus` agent applies the answers to the plan as plan-format.md says and brings the spec and its checklist in line. For an answer that is not the recommended one, it also runs `risk-issue` again and replaces the risk report.
3. If that opens a new real choice or a new risk to accept, ask only that, for that task. Otherwise add `Review: Approved` and go on to Prepare.

## Stuck tasks

When a phase agent cannot continue (spec does not answer a product decision, a test it cannot fix, conflicting instructions, an action outside the hard limits): it returns `status: needs_you` with one concrete question and a recommended answer. The orchestrator marks the task `needs_you`, keeps the worktree, starts the next queued task, and pings the user.

When the user answers a task that stopped after Prepare, an `opus` agent updates the plan and the spec in the worktree, then the task goes on there from the phase that stopped.

## Budget

- If `budget-tokens` is set, sum `tokens_used` from phase results into the state file, per phase and per model.
- At 80%: ping the user once. At 100%: start no new task or phase; let running agents finish their current step, then stop them.
- If phase results do not report token usage, the budget cannot be enforced. Say so in the first status line and rely on `max-parallel`, `max-review-rounds` and model routing only. Do not invent numbers.

## When to ping the user

Load `PushNotification` through `ToolSearch` (`select:PushNotification`) before the first ping. Ping only for:
- the plan questions are ready: one ping for all tasks, not one per task
- a task becomes `needs_you` after the Plan phase, or `failed`
- budget reaches 80% or 100%
- the whole run is finished

Anything else (progress, one task finishing) goes to the state file and a one-line status in the session, not a notification. Each ping is at most 2 short lines: what happened and the one thing the user has to do.

## STEP 3: Final summary

When no task is `queued` or `running`, report once, concisely, in the order below. If tasks are still waiting for an answer, list them with their question; once answered, they run on and get their own summary at the end.
- **Kết luận**: N done, N need you, N failed, N blocked
- per done task, first the diagram report: its absolute path in the worktree, to open in Markdown Preview there so its links open the new code, then what needs attention and what differs from the plan (say "none" when there is none). A short plan has no report: give the main changes instead, one line each
- per task: PR link, rounds used, open MUST count, risks to test (from the risk report), worktree path, or the question waiting for the user
- with `auto-approve-spec=true`: every option and risk taken without the user, one line each, with the plan path
- budget used per model, and any escalation to `opus` with the reason
- profile rules that were applied, and any case where the profile had nothing to say and an agent chose a default

Write the same data back to the state file as the run's feedback record, so `ai-profile` and `ai-score` can use it later. Leave worktrees in place; never remove one. For every task that reached `done` (draft PR open), add one line suggesting removal once the user has finished testing: `git worktree remove <worktree>` run from the main checkout (no `--force`, so it refuses when the worktree has uncommitted files). Once the PR is merged, `scripts/herdr/clean-merged-worktrees` removes the worktree by itself, so say that no manual step is needed after the merge. Do not suggest removal for `needs_you`, `failed` or `blocked` tasks: their worktree holds the state the user needs.

## Rules

- Do not write code yourself. Delegate to the phase agents and the existing skills.
- Do not change a skill or the profile. Do not widen a task beyond its spec.
- A profile trait may break a tie between valid options. It never overrides the spec, the hard limits or a MUST finding.
- Untracked files created in a worktree are lost when it is cleaned up. Anything the user needs (`comment.log`, `implement.md`) must be copied back before the phase agent returns.
