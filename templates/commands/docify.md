---
description: Create or update extended memory documents through interactive clarification, ensuring comprehensive and well-structured documentation.
scripts:
   sh: scripts/bash/create-extended-doc.sh --json "{ARGS}"
   ps: scripts/powershell/create-extended-doc.ps1 -Json "{ARGS}"
---

The user input to you can be provided directly by the agent or as a command argument - you **MUST** consider it before proceeding with the prompt (if not empty).

User input:

$ARGUMENTS

Goal: Create or update extended memory documents in the `/memory/extended/` directory through an interactive clarification process that ensures comprehensive, well-structured documentation.

Note: Extended memory documents are meant to capture knowledge that goes beyond the core constitution - architecture decisions, domain knowledge, integration patterns, operational procedures, and reference materials that can be selectively loaded when needed.

Execution steps:

1. Determine document category from user input or context. If unclear, present category options as a table:
   
   | Category | Description | Examples |
   |----------|-------------|----------|
   | architecture | Technical decisions & system design | API patterns, database schemas, service boundaries |
   | domain | Business rules & domain knowledge | User workflows, business logic, terminology |
   | integration | External system connections | Third-party APIs, webhooks, data formats |
   | operations | Deployment & operational procedures | Monitoring, alerts, incident response |
   | reference | Standards & reference materials | Code standards, checklists, templates |

2. Generate SHORT_TITLE from the document topic:
   - Truncate to maximum 100 characters if longer
   - Preserve the full title as DOC_TITLE for document content
   - The SHORT_TITLE will be used for filename generation with timestamp prefix

3. Run `{SCRIPT}` from repo root **once** with `--category={selected_category} "{SHORT_TITLE}"`. Parse JSON output for:
   - `DOC_FILE` (absolute path to the created document file)
   - `DOC_CATEGORY` (the confirmed category)
   - `FILENAME` (the generated timestamped filename)
   - If JSON parsing fails, abort and instruct user to verify project environment.

   **IMPORTANT**: You must only ever run this script once. The script handles:
   - Directory creation (`/memory/extended/{category}/`)
   - Template copying (`/templates/extended-doc-template.md` → `DOC_FILE`)
   - Filename generation (timestamp-prefixed, kebab-case, <255 chars): `YYYYMMDD-HHMMSS-{short-title}.md`

4. Load the copied document template from `DOC_FILE` to understand the structure and identify all placeholder tokens `[ALL_CAPS_IDENTIFIER]` that need values.

5. Generate (internally) a prioritized queue of candidate clarification questions (maximum 5). Do NOT output them all at once. Apply these constraints:
    - Maximum of 5 total questions across the whole session.
    - Each question must be answerable with EITHER:
       * A short multiple‑choice selection (2–5 distinct, mutually exclusive options), OR
       * A one-word / short‑phrase answer (explicitly constrain: "Answer in <=5 words").
   - Only include questions whose answers materially impact document structure, content organization, examples needed, or maintenance approach.
   - Ensure category coverage balance: attempt to cover the highest impact unresolved areas first; avoid asking two low-impact questions when a single high-impact area (e.g., content scope) is unresolved.
   - Exclude questions already answered, trivial stylistic preferences, or implementation details (unless blocking correctness).
   - Favor clarifications that reduce ambiguity in document purpose or prevent misaligned content creation.
   - If more than 5 categories remain unresolved, select the top 5 by (Impact * Uncertainty) heuristic.

   Question categories to consider:
   - **Content scope**: What specific topics should be covered?
   - **Target audience**: Who will use this document and how?
   - **Related systems**: What other components/docs does this relate to?
   - **Examples needed**: What concrete examples would be helpful?
   - **Maintenance**: How often should this be updated?

6. Sequential questioning loop (interactive):
    - Present EXACTLY ONE question at a time.
    - For multiple‑choice questions render options as a Markdown table:

       | Option | Description |
       |--------|-------------|
       | A | <Option A description> |
       | B | <Option B description> |
       | C | <Option C description> | (add D/E as needed up to 5)
       | Short | Provide a different short answer (<=5 words) | (Include only if free-form alternative is appropriate)

    - For short‑answer style (no meaningful discrete options), output a single line after the question: `Format: Short answer (<=5 words)`.
    - After the user answers:
       * Validate the answer maps to one option or fits the <=5 word constraint.
       * If ambiguous, ask for a quick disambiguation (count still belongs to same question; do not advance).
       * Once satisfactory, record it in working memory (do not yet write to disk) and move to the next queued question.
    - Stop asking further questions when:
       * All critical ambiguities resolved early (remaining queued items become unnecessary), OR
       * User signals completion ("done", "good", "no more"), OR
       * You reach 5 asked questions.
    - Never reveal future queued questions in advance.
    - If no valid questions exist at start, immediately report no critical ambiguities.

7. Integration after EACH accepted answer (incremental update approach):
    - Maintain in-memory representation of the document loaded from `DOC_FILE` plus the raw file contents.
    - For the first integrated answer in this session:
       * Ensure a `## Clarifications` section exists (create it just after the Context section if missing).
       * Under it, create (if not present) a `### Session YYYY-MM-DD` subheading for today.
    - Append a bullet line immediately after acceptance: `- Q: <question> → A: <final answer>`.
    - Then immediately apply the clarification to the most appropriate section(s):
       * Content scope → Update or add content in main sections with specific topics and boundaries
       * Target audience → Update Overview section with audience-specific language and use cases
       * Related systems → Update Related Documents section with cross-references and integration points
       * Examples needed → Add concrete examples in appropriate sections with real-world scenarios
       * Maintenance approach → Update metadata and add maintenance notes in document footer
    - If the clarification invalidates an earlier ambiguous placeholder, replace that placeholder instead of duplicating; leave no obsolete contradictory text.
    - Save the document file AFTER each integration to minimize risk of context loss (atomic overwrite).
    - Preserve formatting: do not reorder unrelated sections; keep heading hierarchy intact.
    - Keep each inserted clarification minimal and actionable (avoid narrative drift).

8. Validation (performed after EACH write plus final pass):
   - Clarifications session contains exactly one bullet per accepted answer (no duplicates).
   - Total asked (accepted) questions ≤ 5.
   - Updated sections contain no lingering vague placeholders the new answer was meant to resolve.
   - No contradictory earlier statement remains (scan for now-invalid alternative choices removed).
   - Markdown structure valid; only allowed new headings: `## Clarifications`, `### Session YYYY-MM-DD`.
   - Terminology consistency: same canonical term used across all updated sections.

9. Write the updated document back to `DOC_FILE`.

10. Report completion (after questioning loop ends or early termination):
   - Number of questions asked & answered.
   - Path to updated document.
   - Sections touched (list names).
   - Coverage summary table listing each question category with Status: Resolved (was unclear and addressed), Deferred (exceeds question quota or better suited for later), Clear (already sufficient), Outstanding (still unclear but low impact).
   - If any Outstanding or Deferred remain, recommend whether to proceed with document or run `/docify` again later.
   - Suggested next steps for document usage and AI agent integration.

Behavior rules:
- If no meaningful ambiguities found (or all potential questions would be low-impact), respond: "No critical ambiguities detected worth formal clarification." and suggest proceeding.
- If document template missing, instruct user to verify project environment (do not create a new template here).
- Never exceed 5 total asked questions (clarification retries for a single question do not count as new questions).
- Avoid speculative content questions unless the absence blocks document clarity.
- Respect user early termination signals ("stop", "done", "proceed").
- If no questions asked due to full coverage, output a compact coverage summary (all categories Clear) then suggest advancing.
- If quota reached with unresolved high-impact categories remaining, explicitly flag them under Deferred with rationale.
- Always validate category selection before proceeding
- Ensure filenames are descriptive and follow kebab-case convention
- If document already exists, preserve existing structure unless explicitly updating
- Cross-reference related documents when relevant
- Include practical examples where possible
- Keep technical depth appropriate for the intended audience

Error handling:
- If `/memory/extended/` directory doesn't exist, create it with category subdirectories
- If template file missing, create a basic structure inline
- If user input is too vague, ask for clarification before starting document creation

Context for generation: {ARGS}
