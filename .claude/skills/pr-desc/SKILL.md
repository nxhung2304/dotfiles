---
name: pr-desc
model: claude-sonnet-5-5
allowed-tools: Bash(git:*), Bash(gh pr list:*), Bash(gh pr view:*), Bash(ls:*), Read
description: Generate a short, plain-language PR description from the diff/commit log between the current branch and base, so a leader/reviewer understands what was done at a glance. Prints content only — does not create/update the PR on GitHub. Defaults to Vietnamese, accepts a `lang` override via ARGUMENTS. Trigger on "viết PR content", "tạo nội dung PR", "tóm tắt PR", "pr-desc", "write PR description".
---

Read the diff + commit log between the current branch and the base branch → summarize into a short, easy-to-understand PR description.

**Language:**
- Default output language: Vietnamese
- If ARGUMENTS specifies a language (e.g. `lang: en`, `lang: english`, `en`, `tiếng anh`), write the output in that language instead
- Keep the section headers translated to match the chosen language (e.g. `## Summary` / `## What was done` / `## Evidence` / `## Merge Danger` for English)
- Bilingual: if ARGUMENTS asks for two languages (e.g. `lang: vi+en`, `bilingual`, `song ngữ`; defaults to Vietnamese + English when no pair is named), write the full description in the first language, then a `---` line, then the same content in the second language — both inside the same code block, same bullets in the same order, shared trailing parts (e.g. `closes #N`, attribution) written once at the end

**Steps:**

1. Determine the base branch:
   - `git symbolic-ref refs/remotes/origin/HEAD` (fallback: try `main`, then `master` if the above has no output)
   - Determine the current branch: `git branch --show-current`
   - If currently on the base branch → tell the user there is nothing to summarize, stop
   - `gh pr view --json number,body,state` — if the branch has an OPEN PR, use **update mode** (below) instead of steps 3–4

**Update mode** (PR already exists):
- Compare the commits in `git log <base>..HEAD` with the current PR body; keep only the commits whose change the body does not describe yet (e.g. fixes after review)
- Nothing new and no accepted risk missing from the body → tell the user the PR body already covers every commit, stop
- An accepted risk (see the accepted-risk rule) the body does not mention yet counts as new, even with no new commit
- Otherwise add as little as possible:
  - Default: one short line (bullet or sub-bullet) for each new change, placed inside the existing section/bullet it belongs to; say exactly which line to paste it under
  - A new `###` section (at the end of the body, before the closing/issue section) only when the change fits no existing bullet: heading + 1 line
  - Leave out internal fixes the reviewer does not need in order to decide (rare edge cases already covered by a test)
  - Before/after table only when the reviewer needs the numbers to decide; having evidence is not a reason on its own
  - A risk/trade-off line only when the change brings one the reviewer must know
- Write it as part of the PR description, not as a reply to the reviewer: no "theo review", no "ご指摘", no commit hash
- Match the language and section style of the existing body; no `closes` line
- Then continue at step 5

2. Gather context:
   - `git log <base>..HEAD --oneline` — list of commits
   - `git diff <base>...HEAD --stat` — which files changed, lines added/removed
   - If the commit messages aren't clear enough to understand the change, also read `git diff <base>...HEAD` for the important files
   - If the issue number is known, find its docs with `ls specs/issues/ | grep '^<n>-'` and read what exists (the issue/spec file, `comment.log`, `testcases.md`, `report.md`). Take from them:
     - items deliberately left out of scope or left for a later fix
     - behaviour changes listed under impact/影響範囲 that the diff alone doesn't show
     - the test checklist and any test results already recorded
     - related issues the spec says share the same cause or should be merged
     - accepted-risk candidates: open entries in `comment.log` ("Spec to review", "Pending confirmation", Assumption-based findings). Never put them in the PR on your own: before writing, ask the user in one short question which of them they accepted, and include only those (see the accepted-risk rule below)
     - deliberate deviations from the issue recorded in the spec files (e.g. marked "deviates from the issue" or "state in the PR"): list them in a "Differences from the issue" section right after the summary, one line each: bold label for what differs, then the reason in the same line (`…, because …`)

3. Pick the format:
   - Run `gh pr list --author @me --state all --limit 5 --json body`
   - If at least 3 of these PRs share the same section headings, use those headings in the same order instead of the default template below. Map the content onto them (summary, what was done, tests/evidence, notes/risks, related issues)
   - Checkbox sections in that template (e.g. change type, monthly report): tick the change type that matches the commits, and copy the other checkboxes as ticked in the most recent PR
   - If the gh command fails or no shared headings are found, use the default template below

4. Write the PR content in the target language, following this format:

```
## Tóm tắt
- [1 bullet (max 2): WHAT changed and WHY in one sentence — written so someone who doesn't read code can understand, avoid detailed code jargon]

## Đã thực hiện
- **[Short group label]**: [one change/feature at a user/business-understandable level, one line]
- **[Short group label]** (when it has several points):
  - [one point per sub-bullet]
- [Max 3-4 bullets. Group by feature/purpose; merge related removals/changes into one bullet]
- [Don't list individual files, pods/packages, config keys or class names — describe the kind of thing ("gỡ pod AWS, file cấu hình, entitlement Push"), the reviewer reads names in the diff]

## Bằng chứng
- **Trước:** [kết quả/hành vi trước khi sửa]
- **Sau:** [kết quả/hành vi sau khi sửa]

## Rủi ro merge
- [Only items the reviewer must know, each as a bold label + sub-bullets when it has several points: out-of-scope items left for later, known risks, behaviour changes the user will notice, breaking change, migration/schema change and how it was tested, new config/env or setup step (e.g. `pod install`)]

closes #[issue number]
```

(The template above is the Vietnamese default — translate the headers and content to the requested language when one is given.)

4b. Write the PR title (new PR only, skip in update mode):
   - Format: `[Type] Subject` — Type is the capitalised change type (Feature, Fix, Docs, Refactor, Chore, Test, Perf, Style); Subject is the commit-style subject without the `type(scope):` prefix, in English, imperative
   - If at least 3 PRs from step 3 share another title format, follow that format instead

5. Print the title on its own line above the code block, then the content in a code block, and also write the content to a file in the scratchpad and give a `pbcopy < <path>` command. Do not run `gh pr create` or `gh pr edit` yourself. Below the code block, list every placeholder the user must fill in and every related issue suggested for `closes`.

**Rules:**
- Prioritize BREVITY — a leader/reviewer should understand what was done within 10-15 seconds of reading
- Write from the "what was accomplished" angle, not "how the code changed"
- No function, variable, class or API names in the text: say what the thing does instead (e.g. "app tự bật/tắt tính năng", not the method name)
- Each bullet is one short sentence (about 20 words). Leave out numbers, internal mechanisms and reasons the reader does not need to decide
- Vietnamese must read naturally for a non-developer: short simple sentences, describe what the user/app does instead of technical terms (e.g. "thông báo lỗi" not "alert", "app đang chạy nền" not "background", "chuyển sang màn tiếp theo" not "present"); keep a term only when there is no plain equivalent
- Before printing, reread every sentence as a reader who does not know how the code works: if it only makes sense with internal knowledge (how data is stored, queued or rotated), rewrite it as the result the reader can see (e.g. "app không bị chậm" instead of "không chặn luồng chính"). This applies to reasons too: state the concrete consequence the reader can picture, and when the reason depends on hidden app behaviour (soft delete, renamed data), name it in parentheses.
- Spell out an acronym of an external service or product the first time it appears (e.g. "ACS (Azure Communication Services)"), unless the PR template or issue title already uses it
- One idea per bullet: when a bullet has several points, split them into sub-bullets — never chain them with `;`, `,` or extra sentences. This also covers labelled bullets (`**Risk**: …`): the label line holds the main point, each further point (cause, impact, how it was checked) is its own sub-bullet. Before printing, check every bullet: more than one sentence or any `;` → split it
- No emoji/icons (✅ ❌ 🚀 …); write results in words (OK / NG, 停止 / 収集中)
- Keep formatting light: at most one bold label per bullet, `code` only for literal names (paths, commands, endpoints), links only to verified targets (issue/PR number from branch name or commits, docs that exist in the repo)
- If there are multiple unrelated groups of changes, list them as separate bullets in "Đã thực hiện" instead of blending them together
- Leave out minor cleanups (deleted comments, unused variables/imports) and things that were kept unchanged — they don't help the reviewer decide
- "Bằng chứng": only from what is stated in the conversation, commits or the issue's spec files (test run, output, screenshot the user mentioned); never invent a before/after. If there is none but the spec has a test checklist, keep the section and list each checklist case with a placeholder `[result / video to fill in]` (translated to the output language). Drop the section only when there is neither evidence nor a checklist
- Test results taken from `testcases.md`: summarize, never list every case (the per-case placeholder list above is only for a checklist with no results yet)
  - 2-3 lines in total: what kinds of cases passed, the device used, and what was simulated rather than a real failure
  - Group the cases by kind and describe each group in plain words; never use internal IDs or labels from `testcases.md` (case numbers, group names) — the reader cannot look them up
  - Say which cases were re-run after the last code change, and that the others ran on earlier code
  - Keep a before/after table only for the one case that proves the fix
  - Count a case as passed only if `testcases.md` or the conversation records it; never infer it
- "Rủi ro merge": don't write filler lines that tell the reviewer nothing (e.g. "revert là về như cũ", "ảnh hưởng màn X"). If there is nothing to report, drop the whole section
- Accepted risk (the user accepted it, listed in "Rủi ro merge"): keep only what the leader needs to decide
  - One line each, at most 3 lines in total; merge items with the same cause
  - One plain sentence: what can go wrong for the user/app, then why it does not matter now (e.g. "Có thể mất vài dòng log nếu …. Hiện app … nên không ảnh hưởng."). Add how it will be handled only when the reader would otherwise ask
  - No test figures or explanation of the cause
  - If it was never tested on a real device, say so in plain words; never present it as verified
  - No code/class names, no history of the discussion, no options list
- Mention a test result only if it is stated in the conversation, commits or the issue's spec files; never invent one
- A test line points to a video/screenshot only when that media shows that exact case; split the line when only part of it is shown
- `closes #N`: take N from the branch name (`#(\d+)`) or a commit's `closes #N`; if none is found, drop the line instead of leaving `closes #`
- Related issues from the spec (same cause / to be merged): don't add them to the code block — suggest them below it for the user to confirm
- State each point once in the whole description: a result in the test section is not repeated in the summary or under a video/screenshot. Captions under media say only how it was produced (what was simulated); the test list points to the media by number instead.
- Keep the PR about the change: deploy/runbook steps, follow-up tasks and who-does-what go to the author's own notes, not the PR, unless the PR template has a section for them.
- Before printing, reread the whole body as the leader: if a section can be cut without losing something they need to decide on merging, cut it. From the spec files, take only decisions the reviewer would otherwise ask about, not every recorded decision. Skip anything the issue itself already states (behaviour changes, agreements, risks the issue lists): the PR closes the issue, so the reader has it; keep only what was decided or found during the work.
