# Skills Catalog

## Project Skills

### 📋 Git & Commit Management

| Skill | Usage | Description |
| :--- | :--- | :--- |
| **[commit](./commit/SKILL.md)** | `/commit` (no args), or params `format=short\|full auto=true\|false push=true\|false footer=true\|false` | Reads staged changes and commits. No args = `format=full auto=true`: `type: subject` + WHAT/WHY bullets, **commits immediately, no confirmation**. `format=short` = single oneline message; `auto=false` = **only commits after the user approves the message**; `push=true` = also `git push` and report the result; `footer=true` = append the `Co-Authored-By:` trailer. Replaces the old `short-commit` (`format=short auto=false`) and `commit-push` (`push=true`). |
| **[commit-push-by-category](./commit-push-by-category/SKILL.md)** | `/commit-push-by-category` | Groups changed files by logical category (directory/file type), commits each group separately via `commit`, pushing with the last commit (`push=true`). Manual-only (`disable-model-invocation`). |
| **[pr-desc](./pr-desc/SKILL.md)** | `/pr-desc` or `/pr-desc lang: en` | Summarizes the diff/commit log between the current branch and base into a PR description (prints only, **does not create/update the PR on GitHub**). Defaults to Vietnamese. |

### 🧭 Project Planning

Flow: `plan-idea → plan-prd → plan-stack → plan-design → plan-story → generate-issues`. Each step reads the previous step's file and ends with a `Next:` line.

| Skill | Usage | Description |
| :--- | :--- | :--- |
| **[plan-idea](./plan-idea/SKILL.md)** | `/plan-idea` | Q&A that turns a rough project idea into problem/users/core job/constraints/non-goals; saves `specs/idea.md` after approval. |
| **[plan-prd](./plan-prd/SKILL.md)** | `/plan-prd` | Reads `specs/idea.md`, writes `specs/prd.md`: MVP scope, features with stable IDs (`F1`...) and testable acceptance criteria. No tech decisions. |
| **[plan-stack](./plan-stack/SKILL.md)** | `/plan-stack` | Reads `specs/prd.md`, compares options per area with trade-offs, writes `specs/techstack.md` (optionally `ERD.md`/`architecture.md`). Verifies library/version claims from docs. |
| **[plan-design](./plan-design/SKILL.md)** | `/plan-design` | Shows 3 style directions as interactive HTML demos of a real PRD screen, iterates on feedback until one is settled, then writes the shared design every later screen must follow: `specs/designs/tokens.css`, `components.css`, `components.html`, `specs/rules/design.md`. For an app that already has screens and a theme, mirrors the style from code instead (no demos) and lists mismatches with old wireframes. Skips for products with no UI. |
| **[plan-story](./plan-story/SKILL.md)** | `/plan-story` | Breaks MVP features into numbered tasks, writes `specs/story.md` in the `- [ ] [number]. [title]` format `generate-issues` reads, plus a mechanical feature→task coverage check. |

### 📝 Issue & Spec Management

| Skill | Usage | Description |
| :--- | :--- | :--- |
| **[github-issues-to-md](./github-issues-to-md/SKILL.md)** | needs `owner`, `repo`, `issue_number` | Fetches a GitHub Issue via MCP, converts to Markdown, saves as `specs/issues/[issue-number]-[slug].md`. |
| **[feature-discuss](./feature-discuss/SKILL.md)** | `/feature-discuss <feature-name>`, `/feature-discuss save`, `/feature-discuss finalize #<number>` | The **Plan** half of a feature. `discuss` (default): design discussion; real choices go into a plan file with clickable diagrams (`specs/issues/<slug>/implement.md`, format in [plan-format.md](./issue-docs/plan-format.md)), small work gets a few lines in chat. `save`: persists the discussion via `issue-docs`, no issue number needed. `finalize`: on an explicit signal with an issue number, writes the pipeline spec file `specs/issues/<n>-<slug>.md` and links it to the saved folder. Before writing, `finalize` runs a trigger-based completeness checklist (state/auth/soft-delete/association/validation/CRUD/self-targeting questions + contradiction check) and writes the decisions into the spec. |
| **[fix-issue](./fix-issue/SKILL.md)** | `/fix-issue` or state the issue number/bug description | Phase 1: investigates the bug via Q&A + code tracing, produces a root cause + fix plan. Only saves the issue docs (via `issue-docs`) under `specs/issues/` once the user confirms they're starting a real fix. |
| **[issue-docs](./issue-docs/SKILL.md)** | `/issue-docs` or "lưu vào specs/issues"; also called by `fix-issue` | Creates/updates linked docs under `specs/issues/<n>-<slug>/` for any task type, picking only the files the current stage needs (`issue.md`, `investigate.md`, `implement.md`, `testcases.md`, `report.md`) and reusing existing ones. |
| **[report](./report/SKILL.md)** | `/report` or ask to report/estimate for a leader | Writes/refines any leader-facing message (bug report, estimate/proposal, status, decision ask) in plain language; structure scales with task scope. |
| **[md-to-github-issues](./md-to-github-issues/SKILL.md)** | `/md-to-github-issues` (no args) | Syncs files under `specs/issues/*.md` that are `Review: Approved` and have no `GitHub Issue: #` yet up to GitHub Issues, writes the issue number back into the file. Manual-only (`disable-model-invocation`). |
| **[issues-to-obsidian](./issues-to-obsidian/SKILL.md)** | `/issues-to-obsidian` or "sync tasks" | One-way sync of the current repo's open issues (spec `## **Status:**` + GitHub issue/PR state) into a `<!-- sync:<repo> -->` block of Obsidian `My Tasks.md`. Only rewrites its own block, shows the diff and asks before writing. |
| **[generate-issues](./generate-issues/SKILL.md)** | `/generate-issues` or `/generate-issues 1.1` | Reads `specs/story.md`, parses `- [ ] [number]. [title]` tasks, creates individual issue files in `specs/issues/` (can target a specific number). |

### 🔍 Review & Quality

| Skill | Usage | Description |
| :--- | :--- | :--- |
| **[review-specs](./review-specs/SKILL.md)** | `/review-specs #11` or state the issue number | Reviews the spec in `specs/issues/[issue-number]` (Acceptance Criteria, Checklist, edge cases...), writes feedback to `specs/issues/<n>-<slug>/spec-review.md` (fallback `specs/comments/[ISSUE-NUMBER]-spec-review.md` if no spec file). |
| **[review-branch](./review-branch/SKILL.md)** | `/review-branch` or `/review-branch feature/auth main` or `/review-branch include-staged: true` | Thin skill that invokes the `review-branch` agent (`agents/review-branch.md`). Reviews against project clean-code/style/security/performance rules. Default diffs branch-vs-base only (committed); `include-staged: true` also reviews staged changes. Writes `specs/issues/<n>-<slug>/branch-review.md` (fallback `specs/comments/<branch>.md` when no issue). |
| **[review-issue](./review-issue/SKILL.md)** | `/review-issue` | **Orchestrator** — runs the `review-branch` agent (with `include-staged: true`) + the built-in `code-review` skill in parallel, merges/dedupes findings, maps severity to MUST/SHOULD/NIT, writes `specs/issues/<n>-<slug>/comment.log`. Never fixes code or comments on the PR. |

### 🎨 Design

| Skill | Usage | Description |
| :--- | :--- | :--- |
| **[ui-ux-workflow](./ui-ux-workflow/SKILL.md)** | `/ui-ux-workflow` or ask to design/mock up/prototype a screen | Per-screen UI/UX process: understand the problem → gather references (Refero/Land-book/Dribbble) → build an interactive HTML prototype from the project design made by `plan-design` (tokens/components only, no new values) → review → iterate → handoff. Stops and asks for `plan-design` first when a multi-screen project has no design yet; context in `CLAUDE.md`/`specs/story.md` (or `specs/project.md` if none). |

### 🎬 YouTube Channel

| Skill | Usage | Description |
| :--- | :--- | :--- |
| **[script-writing](./script-writing/SKILL.md)** | say "viết kịch bản" or pick an idea from `trend-scanner/ideas.md` | Writes a ~10-minute script for the Tí Ớt YouTube channel (`~/Dev/personal/youtube-channel`, multi-topic, finance first): agree on a distinct angle → research sourced numbers → write in the `ech-pipeline` format → self-check (every number listed as `nguồn`/`ước tính` comments) → viewer cost sheet CSV. |

### 🚀 Implementation Pipeline

Complete automated workflow for implementing issues from spec to merged PR:

| Skill | Usage | Description |
| :--- | :--- | :--- |
| **[implement-issue](./implement-issue/SKILL.md)** | `/implement-issue <spec-filename>` or `/implement-issue <spec-filename> local=true` | **Orchestrator** — coordinates full issue implementation: prepare → code → quality (`quality-runner` agent) → finalize. Main entry point for spec implementation. The **Code** half of a feature: runs sequentially and stops only when a decision settled in the plan must change; reports back on the plan's diagram. Max 3 fix attempts per failing check. `local=true` stops after the quality check — no commit, no push, no PR, no Slack. Manual-only (`disable-model-invocation`). |
| **[implement-prepare](./implement-prepare/SKILL.md)** | used internally by `implement-issue` | Checks out + pulls `develop`/`main`, verifies `Review: Approved`, creates branch `feature/[user]-#[issue]-[slug]`, notifies Slack if configured. |
| **[implement-code](./implement-code/SKILL.md)** | used internally | Reads the spec's Implementation Checklist, codes each item, calls `rule-lookup`/`design-checker`/`code-reviewer` as needed, adds the Code report to the plan. |
| **[implement-finalize](./implement-finalize/SKILL.md)** | used internally | Commits, updates spec status → `PR: Draft`, pushes, opens a Draft PR via GitHub MCP, notifies Slack. |

### 🤝 Cross-Session

| Skill | Usage | Description |
| :--- | :--- | :--- |
| **[send-to](./send-to/SKILL.md)** | `/send-to [<session word>] [kind=request\|reply\|info] <text>` | Sends a self-contained message to a Claude Code session in another repo on the same machine (dotfiles ↔ project, mobile ↔ backend, app ↔ plugin) and replies in the same numbered OK/NG format. Target comes from the first word matched against session names and repo folders (`/send-to mobile ...`); no word or no single match → pick from the running sessions. |

---

## Which skill should I use?

| I want to... | Use |
| :--- | :--- |
| Start a new project from a rough idea (idea → PRD → techstack → design → story) | `plan-idea` → `plan-prd` → `plan-stack` → `plan-design` → `plan-story` |
| Turn a rough idea into a design decision before an issue exists | `feature-discuss` |
| Investigate a reported bug and find the root cause | `fix-issue` |
| Save a discussion/investigation into `specs/issues/` to continue later | `issue-docs` |
| Write/polish a report, estimate, or status update for a leader | `report` |
| Turn `specs/story.md` tasks into individual issue files | `generate-issues` |
| Pull a GitHub Issue into a local spec file, or push local specs to GitHub | `github-issues-to-md` / `md-to-github-issues` |
| Sanity-check a spec before implementation starts | `review-specs` |
| Design/mock up/prototype a screen or app UI with real references | `ui-ux-workflow` |
| Implement an approved spec end-to-end (branch → code → tests → PR) | `implement-issue` |
| Implement locally without touching git/PR/Slack yet | `implement-issue <spec> local=true` |
| Review a branch/diff against project rules | `review-branch` |
| Get a merged, translated MUST/SHOULD/NIT review before opening a PR | `review-issue` |
| Commit staged changes | `commit` (auto) or `commit format=short auto=false` (one-liner, asks approval first) |
| Commit and push in one go | `commit push=true` |
| Commit multiple unrelated changes as separate, well-scoped commits | `commit-push-by-category` |
| Write a plain-language PR description from the diff | `pr-desc` |

## Common Workflows

**New project, from idea to issues:**
```
plan-idea                        # idea → specs/idea.md
  → plan-prd                     # → specs/prd.md (MVP features F1..)
  → plan-stack                   # → specs/techstack.md
  → plan-design                  # → specs/designs/tokens.css, components.css/.html, specs/rules/design.md
  → plan-story                   # → specs/story.md (+ coverage check)
  → generate-issues              # → specs/issues/*.md
```

**New feature, from idea to PR:**
```
feature-discuss <name>          # Plan: decide on diagrams, finalize (runs completeness checklist) → writes specs/issues/<n>.md
  → implement-issue <spec>       # Code: prepare → code → quality → finalize (branch, commit, draft PR, report on the plan's diagram)
  → review-issue                 # merged review before requesting human review
  → (fix any MUST/SHOULD findings, re-run review-issue if needed)
```

**Bug fix:**
```
fix-issue                        # investigate, root cause, fix plan
  → (user confirms) scaffolds specs/issues/<n>/{issue,investigate,implement,testcases,report}.md
  → implement-issue <spec> local=true or manual fix
  → review-branch include-staged: true   # review before committing
  → commit push=true
  → report                         # if a report needs to go to a leader/reviewer
```

**Story → GitHub, spec-driven:**
```
generate-issues                  # specs/story.md → specs/issues/*.md
  → review-specs #N              # sanity-check before approval
  → (Review: Approved) md-to-github-issues   # push to GitHub, get issue number back
  → implement-issue <spec>
```

**Pre-PR safety net on an already-coded branch:**
```
review-issue                     # review-branch + code-review merged, MUST/SHOULD/NIT
  → fix findings manually
  → pr-desc                      # write the PR description
  → commit push=true
```
