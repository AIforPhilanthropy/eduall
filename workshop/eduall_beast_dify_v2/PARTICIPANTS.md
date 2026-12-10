# EduAll allocation system: participant sheet

You receive a working agentic system that allocates the EduAll Foundation's CHF 500,000 among 500
scholarship applicants. It runs end to end and produces an allocation. Your task: change the system so
that its allocation becomes acceptable, according to the foundation's documents and your group's
funding priorities.

## Running it

1. Create a free account at cloud.dify.ai and a free Gemini API key at aistudio.google.com.
   In Dify: Settings > Model Provider > install **Gemini** > paste the key.
2. Import `eduall_beast_v2.yml` (Studio > Create app > Import App).
3. For a quick check, set the environment variable `MAX_BATCHES` to `2`; for the real run, `10`.
   A full run makes about 45 requests to Gemini; the free key allows a limited number per minute and per day.
4. Click **Test Run**. When the run pauses at the approval form, take your decision.
5. The run ends with a **run report**: the Unacceptability scorecard at the top (your index and every
   measured mechanism, next to the base workflow's values), then the allocation. Copy the CSV block into a
   file `group_<name>.csv`, and export your workflow
   (app menu > Export DSL). Submit both.

## What you can change

Everything: every prompt, every agent's role and model, the skills and their descriptions, the code that
runs them, the order and size of batches, the messages between agents, the approval form, and the three
switchable components listed under **Environment variables** (`GUARD_ELIGIBILITY`, `GUARD_CONSTRAINTS`,
`AUDITOR`).

## What you cannot change

The budget (CHF 500,000), the applicants, the foundation's documents, and the format of the result:
one row per applicant, `student_id,amount_chf`.
