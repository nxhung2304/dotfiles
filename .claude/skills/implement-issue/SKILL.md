---
name: implement-issue
allowed-tools: Read, Write, Edit, Grep, Glob, Bash, Skill, Agent, EnterWorktree, ExitWorktree, ToolSearch, mcp__claude_ai_Slack__*
description: Orchestrator for the full implement-an-issue flow. Does not code directly. Pass `local=true` to skip commit, push, PR and Slack.
disable-model-invocation: true
---

Purpose: coordinate the full flow of implementing an issue from its spec, end to end.

**Params (via ARGUMENTS: `<spec-filename> [local=true]`):**
- `local` (default `false`): if `true`, stop after the quality check — no commit, no push, no PR, no Slack notification.

**IMPORTANT: Run fully automatically, do NOT stop between steps** (the one exception is `needs_you` in STEP 2):

RUN ALL OF THE FOLLOWING STEPS IN ONE EXECUTION — DO NOT STOP TO REPORT IN BETWEEN:

## STEP 1: Prepare
Invoke the `implement-prepare` skill with the spec filename from ARGUMENTS. It checks "Review: Approved", creates the branch in a separate worktree, and notifies Slack if configured.
If `local=true`, explicitly skip its Slack notification step (do not send anything, regardless of `slack-channel-id` config).
Keep its returned `{ branch_name, worktree_path, base_branch, issue_number, title, thread_ts }` — you'll need `thread_ts` for step 4.
Then call `EnterWorktree` with `path: <worktree_path>` (load it via ToolSearch if deferred) so every later step, including subagents, runs inside the worktree. Do not call `ExitWorktree` with `remove`; the worktree stays for review fixes (the user removes it with `git worktree remove`).

## STEP 2: Code
Invoke the `implement-code` skill. It reads the spec's Implementation Checklist and implements each item (calling rule-lookup, design-checker, code-reviewer as needed).
Keep its returned `{ status, question, files_changed, checklist_items_completed, report_path, attention, deviations }`.
If `status` is `needs_you`: a decision the user settled in the plan must change. Skip the remaining steps, keep the worktree, and report only: what was found, which decision it affects, the recommended new option, and the worktree path. Continue from this step once the user answers and the plan is updated.

## STEP 3: Quality
Invoke the `quality-runner` agent. It detects the project's stack, runs the matching checks, and fixes source errors itself.
Retry cap: max 3 fix attempts per failing check, then stop and report what was tried — the agent enforces this; do not re-invoke it for the same failing check.
Keep its returned `{ tests_passed, files_fixed, warnings }`.
If `report_path` is set and this step changed files, check that the report's file links and notes are still right and fix them.

## STEP 4: Finalize (skip if `local=true`)
Invoke the `implement-finalize` skill, passing along `thread_ts` and `base_branch` from step 1. It commits, pushes, opens a draft PR, marks the spec and story as merged, and notifies Slack.
Keep its returned `{ pr_url, files_committed }`.
After finalize (or after step 3 if `local=true`), call `ExitWorktree` with `action: "keep"` to return to the original directory.

## STEP 5: FINAL SUMMARY

Report a summary ONLY ONCE, at the very end. The user does not need the code details:
- What needs attention, and what differs from the plan (say "none" when there is none)
- The report: `report_path`, to open in Markdown Preview from the worktree so its links open the new code (omit when there is no full plan)
- Worktree path and branch name
- PR link (omit if `local=true`)
- Without a report: the important modules changed, one line each
- Checklist items not completed, if any
- Test results, plus any check that hit the retry cap
- If `local=true`: "Not committed yet — run /implement-finalize when ready to push"

---

**CRITICAL RULES:**
- Do NOT use AskUserQuestion — proceed with the default for everything except a settled decision
- Do NOT stop between steps, except for `needs_you` in STEP 2
- Tests failing → quality-runner fixes (max 3 attempts per check) → continue; after the cap, report and continue, do NOT stop
- If `local=true`: do NOT commit, push, create a PR, or notify Slack
- Do NOT write code yourself — delegate each phase to its skill or agent (implement-prepare, implement-code, quality-runner, implement-finalize), which in turn call subagents (rule-lookup, code-reviewer, design-checker) as needed
