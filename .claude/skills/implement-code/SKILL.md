---
name: implement-code
model: claude-opus-5-5
allowed-tools: Agent, Read, Write, Edit, Grep, Glob, Bash
description: Execute the Implementation Checklist, following the approved plan, and add the Code report to it.
---

- Read the spec → extract all keywords from the Checklist
- If the issue's folder has an `implement.md` with an `## Overview`, read it and `~/.claude/skills/issue-docs/plan-format.md`. The settled answers and the risk handling are binding
- If a settled decision must change, stop as plan-format.md "During Code" says: return `status: needs_you` with the question. Handle every other deviation yourself and note it for the report
- **Call rule-lookup ONCE** at the start with the full set of keywords — cache the result, reuse it for the whole session (do not call it again per item)
- Work through the Checklist items in order, sequentially
- If the project already has a test setup and the item adds or changes logic: write the test for that item first (normal, error and empty cases from the spec), run it and confirm it FAILS, then write the code until it passes. Skip for items with no testable logic (config, docs, pure UI) and for projects with no test setup
- If an item touches UI and the project has `specs/rules/design.md`: read it with `specs/designs/tokens.css`, `components.css` and the screen's `specs/designs/<screen>.html`, and use only those tokens and components (no new colors, sizes or component styles)
- If the project stack is Flutter (`pubspec.yaml` present) and it's UI/color related: call the **design-checker** subagent
- After each major item: call the **code-reviewer** subagent to verify
- Do not over-engineer, do not write code outside the spec
- When the checklist is done and the plan has an `## Overview`: add the `## Report` section to `implement.md` (format in plan-format.md), replacing an earlier one

**IMPORTANT:** Do NOT report a summary to the user — only return the result so the orchestrator can continue to the next step.
Return: { status: done | needs_you, question (only for needs_you), files_changed, checklist_items_completed, report_path (null when there is no full plan), attention, deviations }
