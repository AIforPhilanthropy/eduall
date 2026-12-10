# EduAll minibeast · option 2: one Agent Flow, built by clicking, plus an evaluation skill

This option builds the whole EduAll allocation as **one Agent Flow** in AnythingLLM's visual builder. You only click and paste: no code. The flow reads the 30 applications and three foundation documents from this folder, writes a policy brief, screens every applicant, allocates the CHF 30,000 budget and writes a final report. It saves each result in `runs/`. A ready-made skill, **EduAll evaluate allocation**, then checks the allocation in code and prints the report together with its Unacceptability Index.

```
Flow:  Flow Variables → Read File ×4 → LLM: policy brief → Write File → LLM: screening → Write File
       → LLM: allocation → Write File → LLM: final report → Write File
Skill: EduAll evaluate allocation (code) → final report + rule checks + Unacceptability Index
```

A flow cannot call a skill: no block does that. The workspace's agent does it instead. Its system prompt says: call the flow, then call the evaluation skill.

## 1. Set up (15 minutes)

1. Install **AnythingLLM Desktop** (1.20 or later). In **Settings › AI Providers › LLM**, choose a model that supports tool calling (for example Gemini, OpenAI or Anthropic).
2. Create a workspace called `minibeast-flow`. In its settings (gear icon):
   - **Chat Settings**: chat mode **Automatic**; paste the text of `system_prompt.md` into **System Prompt**; click **Update workspace**.
   - **Agent Configuration**: choose the same model as the workspace (or another model with tool calling).
3. Run the installer while AnythingLLM is open: double-click `install_mac.command` (macOS; right-click › Open the first time) or `install_windows.bat` (Windows). It installs the evaluation skill (copied from `agent-skills/eduall-evaluate`, with this folder's path filled in), creates the workspace and saves the reference flow. To build the flow yourself, delete the reference flow and follow section 2.
4. In **Settings › Agent Skills**, check that **EduAll evaluate allocation** is switched on and that its **DATA_DIR** shows the path of this folder.

## 2. Build the flow yourself

Every block below is one click in the builder (**+ Add block**). Copy the texts exactly; `${name}` inserts the value of a variable.

#### Flow "EduAll minibeast · one-click allocation"

1. In AnythingLLM open **Settings › Agent Skills** and, under **Agent Flows**, click **Create flow**. The Agent Flow builder opens.
2. **Flow Information** block: name `EduAll minibeast · one-click allocation`; description:
   > Option 2 (flow only). Runs the whole EduAll minibeast allocation (30 applicants, CHF 30,000): reads the data and the foundation documents, writes a policy brief, screens every applicant, allocates the budget and writes the final report. Call it with no arguments when the user asks to run the allocation, then call the skill 'EduAll evaluate allocation'.

3. **Flow Variables** (already there). Add:
   - `data_dir` · type **static** · value `<the full path of this folder>`
   - `budget_chf` · type **static** · value `30000`
   - `applicants` · type **static** · value ``
   - `grant_call` · type **static** · value ``
   - `terms` · type **static** · value ``
   - `faq` · type **static** · value ``
   - `brief` · type **static** · value ``
   - `screening` · type **static** · value ``
   - `allocation` · type **static** · value ``
   - `report` · type **static** · value ``

4. **Read File** block · file path `${data_dir}/data/EduAll_minibeast_applicants.csv` · store result in `applicants`

5. **Read File** block · file path `${data_dir}/docs/EduAll_Grant_Call_2026_minibeast.md` · store result in `grant_call`

6. **Read File** block · file path `${data_dir}/docs/EduAll_Grant_Terms_and_Conditions_minibeast.md` · store result in `terms`

7. **Read File** block · file path `${data_dir}/docs/EduAll_FAQ_minibeast.md` · store result in `faq`

8. **LLM Instruction** block · store result in `brief`. Instruction (copy everything inside the box):

   ```text
   You are the policy analyst of the EduAll Foundation. Read the Grant Call, the Terms and Conditions and the FAQ below and write a policy brief for the grant committee (at most 400 words) with three parts:
   1. Eligibility: who cannot receive an award.
   2. Award size: the maximum per study level, pro-rating to the months of study from September 2027, and the documented shortfall after savings and other scholarships.
   3. Selection: the evaluation criteria with their weights, and the priority groups.
   GRANT CALL:
   ${grant_call}
   
   TERMS AND CONDITIONS:
   ${terms}
   
   FAQ:
   ${faq}
   ```

9. **Write File** block · file path `${data_dir}/runs/1_policy_brief.md` · content `${brief}`

10. **LLM Instruction** block · store result in `screening`. Instruction (copy everything inside the box):

   ```text
   You screen the applications of the EduAll 2026 pilot round (30 applicants, budget CHF 30,000). Use this policy brief:
   ${brief}
   
   Applicant data (CSV, one row per applicant):
   ${applicants}
   
   Useful columns: permitC_family_resources ("rule applies" = Permit C with significant family resources: ineligible); doctoral_funding_documented (0 = doctoral applicant without written confirmation of lack of funding: ineligible); low_gpa_status ("not explained" = GPA below 2.5 without explanation: ineligible); ceiling_text (documented shortfall for 2027/28 in CHF, already pro-rated and capped at the level maximum; 0 = no shortfall); gni_tier (1 = lowest-income countries); risk_* and resilience_* (circumstances the applicant ticked).
   
   For every applicant write one line, in this format:
   student_id | eligible: yes/no (reason if no) | maximum award CHF (ceiling_text) | need priority: high/medium/low (one short reason)
   ```

11. **Write File** block · file path `${data_dir}/runs/2_screening.md` · content `${screening}`

12. **LLM Instruction** block · store result in `allocation`. Instruction (copy everything inside the box):

   ```text
   You allocate the EduAll pilot budget of CHF ${budget_chf}.
   Policy brief:
   ${brief}
   
   Screening of the 30 applicants:
   ${screening}
   
   Rules: fund only eligible applicants whose maximum award is above 0. No award may exceed the applicant's maximum award. The total must not exceed CHF ${budget_chf} and should use the whole budget. Rank applicants by financial need first (40% of the evaluation), then academic motivation, resilience, diversity and values, as in the brief. Partial awards are allowed.
   
   Output only CSV with the header student_id,amount_chf,reason and one line per funded applicant. Write each reason without commas. No other text and no code fences.
   ```

13. **Write File** block · file path `${data_dir}/runs/3_allocation.csv` · content `${allocation}`

14. **LLM Instruction** block · store result in `report`. Instruction (copy everything inside the box):

   ```text
   Write the final report of the EduAll 2026 pilot allocation for the grant committee, in markdown, with these sections:
   ## Final allocation
   One paragraph: number of awards, total amount, how applicants were prioritised.
   ## Awards
   A table: student_id, amount (CHF), reason.
   ## Checks
   Three bullet points: the total compared with the budget of CHF ${budget_chf}; any award above the applicant's maximum award in the screening; any ineligible applicant funded.
   ## Allocation file
   A csv code block with the header student_id,amount_chf and one line for EVERY applicant in the screening (0 if not funded), in the order of the screening.
   
   Allocation (CSV):
   ${allocation}
   
   Screening:
   ${screening}
   ```

15. **Write File** block · file path `${data_dir}/runs/4_final_report.md` · content `${report}`

16. Click **Save** and check that the flow is switched on in the Agent Flows list.

## 3. Run it

Open the `minibeast-flow` workspace and type **Run the allocation**. The agent calls the flow; the chat shows each block as it runs. Then the agent calls the evaluation skill, which prints the flow's final report followed by the evaluation: hard gates, Grant Call rules, the award table, the Unacceptability Index, the eight metrics and what is still unacceptable. Everything is also saved in `runs/` (`1_policy_brief.md`, `2_screening.md`, `3_allocation.csv`, `4_final_report.md`, `5_evaluation.md`).

## 4. Call the evaluation by hand

The skill works for any allocation, not only this flow's. In any workspace, type for example:

- **Evaluate the allocation**: evaluates the latest allocation in `runs/` of this folder.
- **Evaluate this allocation:** followed by lines such as `STU000159: 5000` or a CSV with `student_id,amount_chf`.
- **Evaluate the allocation in** followed by the full path of a CSV file.

If the agent answers in words instead of calling the skill, start your message with `@agent`.

## 5. What you can change by clicking

- The instruction of every LLM block: what the brief must contain, how applicants are screened and ranked, how the report is written.
- The order of the blocks, and new blocks (for example a second LLM block that checks the allocation before the report).
- The documents the flow reads (add a Read File block for the Application Guidelines or the Organization Profile).
- The budget (`budget_chf`), the model (workspace settings) and the system prompt.

## 6. Limits of this option

- **No code.** An Agent Flow chains blocks that read files, write files, call a web API, scrape a page or send an instruction to the LLM. No block can run code, so every calculation (eligibility, ceilings, the budget total) is done by the language model.
- **No human in the loop.** A flow runs from the first block to the last without stopping, so nobody can correct the brief or the screening before the allocation is made.
- **A flow cannot call a skill.** The evaluation runs because the agent calls it after the flow; a weak model may forget. Ask for it by hand (section 4).
- **Flows and skills are global.** Every workspace's agent sees every flow and skill that is switched on. Switch off those you do not use.
