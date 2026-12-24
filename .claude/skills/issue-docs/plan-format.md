# Plan and Code report format

Shared format for `implement.md`. The user decides in the plan; Claude writes the code and reports back on the same diagram. The user reads the file in Orca's Markdown Preview, looks at the diagrams first and skims the text.

## Full plan or short plan

- **Full plan**: there is at least one real choice, meaning the answer changes the direction, the behaviour the user sees, or a risk they must accept.
- **Short plan**: no real choice. 3–5 lines: what changes, where, and anything to watch. No diagrams, no questions, no report section later.
- Decide everything else yourself. Never invent a question to justify a full plan.

## Rules for every diagram

- Mermaid `flowchart`, written straight into the file. Never paste it through Orca's rich editor, which escapes the fences.
- One short idea per box, about 5 words. Every arrow says what happens, 1–3 words.
- At most 9 module boxes. Above that, drop unchanged modules or split the work.
- One overview for the whole file. Reuse the same ids and names in the risk and report diagrams, so the user learns the picture once.
- Colours carry one meaning each. Copy the `classDef` lines from the templates below and add no other colour.
- Headings that a box links to are short and in English (`Overview`, `Q1`, `R1`, `Risks`, `Report`, `N1`), so the anchor is predictable (`#q1`). All other text is in the user's language.
- Every linked section ends with a link back to its diagram.

## Plan

Pseudocode and flow only: no real code, no file lists, no function names. Sections in this order.

### Overview

New modules are green, changed ones yellow, unchanged ones have no colour. A purple box is a question still waiting for the user.

````markdown
## Overview
**Export chạy nền, không còn làm treo request.**

```mermaid
flowchart TD
  A[Export endpoint]:::changed -->|tạo job| B[Export worker]:::new
  B -->|ghi file| C[(Storage)]
  B -.- Q1{Q1: Lỗi thì làm gì?}:::ask
  click Q1 href "#q1"
  classDef new fill:#d3f9d8,stroke:#2b8a3e,color:#000
  classDef changed fill:#fff3bf,stroke:#e67700,color:#000
  classDef ask fill:#e5dbff,stroke:#5f3dc4,color:#000
```
````

- The bold line states the outcome, not the topic.
- Draw the plan as it will be if the user accepts every recommendation.

### Questions

One `### Q<n>` for each real choice, with 2–4 options and exactly one recommended. Each option has its own small diagram, what is gained, what is lost, and 1–4 lines of pseudocode.

````markdown
## Questions

### Q1
**Worker lỗi giữa chừng thì làm gì?**

#### A. Tự chạy lại, tối đa 3 lần (đề xuất)
```mermaid
flowchart LR
  W[Worker] -->|lỗi| W
  W -->|quá 3 lần| F[Báo lỗi]
```
- **Được:** lỗi tạm thời tự hết, người dùng không phải làm gì
- **Mất:** phải tránh tạo file trùng, báo lỗi muộn hơn

```
nếu lỗi và số lần < 3: chạy lại
ngược lại: đánh dấu hỏng, báo
```

#### B. Dừng và báo lỗi ngay
```mermaid
flowchart LR
  W[Worker] -->|lỗi| F[Báo lỗi]
```
- **Được:** đơn giản, biết lỗi ngay
- **Mất:** lỗi mạng thoáng qua cũng bắt người dùng bấm lại

```
nếu lỗi: đánh dấu hỏng, báo
```

[↑ Toàn cảnh](#overview)
````

When the user answers:
1. Put `**Đã chốt: A** — <reason>` under the question. Keep the chosen option; cut each rejected option to one line with why it was dropped.
2. In the overview, change the box to `Q1: đã chọn A` and remove `:::ask`. Redraw whatever the choice changes.
3. Redo the risks when the choice was not the recommended one.

When the user is away and asked for the recommended options to be taken (`vibe-issue` with `auto-approve-spec=true`):
1. Put `**Tự chọn: A** — <reason>` under the question instead of `Đã chốt`, and keep every option in full, so the user can still change it.
2. In the overview, change the box to `Q1: tự chọn A` and remove `:::ask`.

The plan is ready to approve when no `:::ask` box is left.

### Risks

The overview's modules without colours, plus the risks that remain after the recommended (or settled) choices. Red is what can go wrong, joined by a dotted line to the module that causes it. It leads to a green box (how the plan handles it) or a yellow one (accepted).

````markdown
## Risks
**Hai rủi ro, một đã có cách xử lý.**

```mermaid
flowchart TD
  A[Export endpoint] -->|tạo job| B[Export worker]
  B -->|ghi file| C[(Storage)]
  B -.- R1[R1: Tạo hai file trùng]:::risk
  R1 --> H1[Ghi đè theo mã job]:::handled
  A -.- R2[R2: Cuối tháng quá tải]:::risk
  R2 --> H2[Chấp nhận]:::accepted
  click R1 href "#r1"
  click R2 href "#r2"
  classDef risk fill:#ffe3e3,stroke:#c92a2a,color:#000
  classDef handled fill:#d3f9d8,stroke:#2b8a3e,color:#000
  classDef accepted fill:#fff3bf,stroke:#e67700,color:#000
```

### R1
**Chạy lại tạo hai file trùng.**
- **Khi nào:** worker chết sau khi ghi file, trước khi báo xong
- **Xử lý:** tên file theo mã job, chạy lại thì ghi đè

[↑ Rủi ro](#risks)

### R2
**Cuối tháng nhiều account lớn export cùng lúc.**
- **Khi nào:** hàng đợi dài
- **Chấp nhận:** người dùng chờ lâu hơn, chưa xử lý lần này

[↑ Rủi ro](#risks)
````

- At most 4 risks, the most severe first. List any others in one line under the diagram, so nothing is hidden.
- A risk whose handling changes the direction is a question, not a risk: move it to Questions.
- Accepting a risk is the user's decision. They accept the yellow ones by approving the plan.
- No risk left: write one line and no diagram.

### Steps

The ordered work for the Code phase, one line each, no code. When a separate spec file already has an Implementation Checklist, link to it instead.

## Report

Written at the end of the same file when the code is done. Same modules as the overview. Green matches the plan, yellow needs the user's attention, purple differs from the plan. Unchanged modules keep no colour.

````markdown
## Report
**Đã xong, một chỗ cần chú ý.**

```mermaid
flowchart TD
  A[✓ Export endpoint]:::match -->|tạo job| B[! Export worker]:::attention
  B -->|ghi file| C[(≠ Storage)]:::differs
  N1[N1: Bật worker trước]:::attention -.- B
  N2[N2: Tự xoá sau 7 ngày]:::differs -.- C
  click A href "../../../app/export_endpoint.rb#L12"
  click B href "../../../app/export_worker.rb#L8"
  click C href "../../../app/export_storage.rb#L20"
  click N1 href "#n1"
  click N2 href "#n2"
  classDef match fill:#d3f9d8,stroke:#2b8a3e,color:#000
  classDef attention fill:#fff3bf,stroke:#e67700,color:#000
  classDef differs fill:#e5dbff,stroke:#5f3dc4,color:#000
```

### N1
**Bật worker trước rồi mới deploy API**, nếu không job sẽ nằm chờ.
[↑ Báo cáo](#report)

### N2
**File tự xoá sau 7 ngày.** Plan chưa nói tới; thêm vào vì dung lượng tăng mãi.
[↑ Báo cáo](#report)
````

- A module box opens its main file at the right line: `#L<line>`, path relative to this file. Check that each path exists.
- One `### N<n>` for each yellow or purple note, 1–2 lines: what it is and what the user should do or know. No code walk-through.
- Each `Tự chọn` answer gets a yellow note: what was chosen, with a link to its question.
- Everything matches and nothing needs attention: say so in the bold line and add no notes.
- The user approves the plan, not this report: never use it to slip in a changed decision (see "During Code").

## During Code

- **Stop and ask** only when a decision the user settled must change: a `Đã chốt` answer, or a risk they accepted that turns out worse or a handling that does not work. Give what was found, the affected `Q`/`R`, and a new recommended option. Leave the code as it is until they answer.
- **Everything else**, including a `Tự chọn` answer or a risk the user has not accepted themselves: decide, continue, and record it as a purple note in the report.
