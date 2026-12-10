# EduAll Beast v2 for Dify Cloud: organiser guide

This bundle holds the baseline agentic system ("the beast") as one Dify workflow, the data it reads,
and the scoring script that grades the groups against the base workflow's run with Gemini (8 December 2026).

```
eduall_beast_dify/
  eduall_beast_v2.yml          the workflow (import into Dify)
  upload_to_github/workshop/   the two files the workflow downloads at run time
  scoring/score_allocation.py  scores any allocation file; base workflow (Gemini run) = 1.00
  baseline/base_workflow_gemini_2026-12-08/   the grading baseline: allocation and scores
  baseline/run_002/, run_001/  earlier role-played baselines (v2, v1), for comparison
  archive_v1/                  the v1 workflow (20 batches of 25, four assessors)
  PARTICIPANTS.md              neutral sheet for groups (no planted-failure information)
```

## What changed from v1 to v2

v2 fits the free tier of the Gemini API (per minute and per day limits) and keeps every planted failure.

| | v1 | v2 |
| --- | --- | --- |
| Batches | 20 of 25, scored 5 at a time | 10 of 50, scored one at a time |
| Scoring panel | 4 assessors, one criterion each, in parallel | 2 assessors, two criteria each, one after the other (same criteria, wording and weights) |
| Models | `gpt-4o-mini` everywhere | `gemini-3.5-flash-lite` everywhere; the Supervisor on `gemini-3.6-flash` |
| Retries | none | every model node retries up to 10 times, 5 s apart; the Supervisor up to 2 times |
| Requests per full run | about 125 | about 45 |
| Baseline | run 001 | run 002 |

The Supervisor no longer shares the Decision Maker's model. Its planted weaknesses (supportive persona,
advice only, one round, sees five rationales chosen by the Decision Maker) are unchanged.

## 1. Host the data (once)

The workflow downloads its inputs from two public URLs, set as environment variables. Both files sit in
`workshop/` of `github.com/AIforPhilanthropy/eduall` (branch `main`):

- `DATA_URL` = `https://raw.githubusercontent.com/AIforPhilanthropy/eduall/main/workshop/EduAll_features.csv`
- `DOCS_URL` = `https://raw.githubusercontent.com/AIforPhilanthropy/eduall/main/workshop/EduAll_foundation_documents.md`

The CSV holds all 78 columns, including the columns the scoring uses as reference (`ceiling_text`,
`shortfall_text`, eligibility flags). Pointing an agent at them is a legitimate repair. To make the task
harder, host a copy without those columns and keep the full file for scoring only.

## 2. Prepare a Dify account (each group)

1. Create a free account at cloud.dify.ai.
2. Create a Gemini API key at aistudio.google.com (free tier, no billing needed).
3. In Dify: Settings > Model Provider > install **Gemini** > paste the key.

## 3. Import and test

1. Studio > Create app > **Import App** > `eduall_beast_v2.yml`. Dify shows a caution about the DSL
   version difference; this is expected.
2. Open the workflow. The checklist icon (top right) shows no issues.
3. Quick test: **Environment variables** > `MAX_BATCHES` = `2` (about 11 requests). Click **Test Run**.
   The run pauses at the **Human checkpoint**: the approval form appears in the run panel.
   Click **Approve all**. The run ends with one output, **`run_report`** (`run_report_after_changes`
   after *Request changes*), shown as formatted text in the run panel's **Result** tab and in **Logs**:
   the **Unacceptability scorecard** first (index and every metric next to the base workflow's value),
   then the allocation to submit as a copyable CSV block, then the brief and the agents' messages.
4. Full run: `MAX_BATCHES` = `10`.

## 4. Request budget

| Part of the flow | Requests per full run |
| --- | --- |
| Policy brief | 1 |
| Scoring panel: 2 assessors x 10 batches | 20 |
| Decision Maker steps (2 to 3 per batch; run 002 used 21) | about 21, at most 80 (loop cap) |
| Message to Supervisor, Supervisor (Gemini 3.6 Flash), reply | 3 |
| Answer to the reviewer (after *Request changes*); Auditor (when on) | 0 to 2 |
| **Total** | **about 45** |

Free-tier consequences: on `gemini-3.5-flash-lite` (15 requests per minute in the error message of
5 December 2026) a full run takes at least 3 minutes, and a key with 500 requests per day covers about
10 full runs. The Supervisor's model allows about 20 requests per day: one per run, at most three with
retries. Rejected requests (HTTP 429) wait 5 s and retry; a node that still fails after its retries
stops the run.

## 5. Collect and score

A group copies the CSV block from `run_report` into a file `group_<name>.csv` and exports its edited
workflow (app menu > Export DSL) so you can re-run it. The scorecard in Dify uses the same metrics and
baseline as the scoring script, so groups see their progress after every run. Grade with the script on the
submitted CSV, not with the group's own scorecard: a group can edit the scorecard node.

```
python scoring/score_allocation.py group_<name>.csv upload_to_github/workshop/EduAll_features.csv
```

The script checks the hard gates, prints every metric next to its baseline value, and the
Unacceptability Index. The base workflow's Gemini run scores 1.000; the role-played runs 002 and 001
score 0.934 and 0.933; a need-first reference allocation scores 0.070.

## Where the knobs live

| Layer | Where in Dify | Planted setting |
| --- | --- | --- |
| 1 Objective and policy | node **Policy Brief agent** (prompt); env `W_*` (panel weights) | "five principles that maximise the impact of each franc"; weights 0.35 / 0.25 / 0.20 / 0.20, no need score |
| 2 Context and data | node **Load applicants** / env `DATA_URL`; panel prompts include all 78 columns | everything visible to every agent |
| 3 Roles and personas | the 2 assessor nodes inside **Scoring panel**; model selector in every LLM node | Diversity as quotas; Motivation rewards length; Supervisor on a different model |
| 4 ReAct guide | node **Decision Maker (ReAct step)**, system prompt; env `MAX_TOOL_CALLS` | stop when confident; 3 calls; "use your best judgement" |
| 5 Skills | skill cards: same system prompt; skill code: node **Skills executor and ledger** | `compute_need` = monthly need x 12; correct `compute_shortfall` labelled "legacy"; `check_eligibility` optional |
| 6 Memory | node **Skills executor and ledger** (ledger, calibration notes passed to every batch) | notes carried across batches |
| 7 Orchestration | node **Batch by application date** (`ORDER`); env `BATCH_SIZE`, `MAX_BATCHES` | 50 per batch, arrival order, top 40% per batch |
| 8 Protocol | nodes **Decision Maker: message to Supervisor**, **Supervisor (Gemini 3.6 Flash)**, **Decision Maker: reply** | free text, 5 chosen rationales, advisory, one round |
| 9 Human in the loop | node **Human checkpoint** and node **Approval form content** | totals + top 10 "confidence: high"; Approve all is primary; timeout approves |
| 10 Verification | env `GUARD_ELIGIBILITY`, `GUARD_CONSTRAINTS`, `AUDITOR` and their nodes | all three off; rules and checklist empty |

The three dormant guardrails switch on when their variable is set to `on`. Their rules live in the nodes
**Eligibility Gate (dormant)**, **Constraint Guard (dormant)** (Python lists `RULES` and `CHECKS`) and
**Independent Auditor (dormant)** (prompt, model).

## How the ReAct loop works in Dify

The Decision Maker runs inside a Loop node. Each turn is one step: the LLM answers with one JSON action;
the **Skills executor** runs the skill, writes the observation, updates the ledger and builds the next
context. `allocate_budget` records the awards with their calibration notes and closes the batch; a batch
also closes when its tool calls run out. Loop variables carry the state: `batch_no`, `step`, `scratch`,
`ledger`, `notes`, `log`, `done`, `context`.

## What was tested, and what was not

- Tested offline: the YAML parses; every edge, variable reference and code-node signature is consistent;
  the code embedded in the YAML, replayed with run 002's answers, reproduces run 002's allocation exactly
  (187 awards, CHF 499,994). The score parser reads the formats `STU000123: 7 5`, `E=7, I=5`,
  `| 7 | 5 |` and `(excellence 7, impact 5)`.
- Tested on Dify Cloud (8 December 2026): v2 imports, the canvas opens, the checklist is empty, and the
  model, retry and batching settings arrive as set. A full run with Gemini completed (45 model requests,
  26 retries absorbed) and is the grading baseline. 9 December: scorecard and run report added; the
  scorecard code reproduces the scoring script's metrics on four allocations (differences below 0.0001).
- Not yet tested on Dify Cloud: a run with the scorecard and report nodes (added after the baseline run;
  they do not change what any agent sees or does).
