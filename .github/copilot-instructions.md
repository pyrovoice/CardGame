# GitHub Copilot Instructions

## General Guidelines

- **Concise Explanations**: Provide only essential information to understand the subject. Skip narration of actions being performed.
- **No Documentation Files**: Do not create markdown files to document changes or summarize work unless explicitly requested.
- **README Is User-Maintained**: Do not modify README files unless explicitly requested. Do not use them for agent notes, change summaries, or automatic documentation updates; this also applies when following development or verification skills.
- **Current Checkout Is Authoritative**: Before editing, inspect the current files and branch state relevant to the task. After a branch switch, pull, or rebase, never assume code described in earlier chat history is present in the checkout.
- **Preserve Existing Work**: Treat staged and unstaged changes as user work. Do not revert or overwrite them unless explicitly asked.
- **Test Validation**: Running the test suite is always permitted; validate relevant changes without asking for additional permission.

## Conflict Resolution

When encountering contradictions between different parts of the codebase:

1. **Card Files are Source of Truth**: When test assertions conflict with card definitions (e.g., `.txt` files in `Cards/` directory), assume the **card file is correct** and the test is wrong.

2. **Always Ask**: When two things contradict each other, **ask the user which is correct** before making changes. Do not assume which side is right.

3. **Examples**:
   - If a test expects `AddReduction 2` but the card file has `AddReduction 1`, ask which value is correct
   - If test logic conflicts with game logic, ask for clarification

## Specialist Agent Delegation

- For substantive work that clearly matches a configured specialist agent, invoke that agent even when the user has not explicitly requested delegation.
- Use **Card Designer** for card definitions and balance, **Card Game QA** for test creation or test-focused debugging, and **Engine Dev** for game mechanics, parsers, effects, and core GDScript.
- For work spanning multiple specialties, invoke each relevant agent sequentially with a narrowly scoped task; avoid delegation for simple questions or trivial edits that do not benefit from specialist review.
- The primary assistant remains responsible for checking the current worktree, integrating agent changes, resolving conflicts, and validating the final result.
- Before delegation, provide the specialist with the current task scope and relevant current-checkout context; do not rely on stale conversation summaries or old branch state.

## Code Changes

- Use `multi_replace_string_in_file` when making multiple independent edits for efficiency
- Include 3-5 lines of context before and after changes in `replace_string_in_file`
- Do not announce which tool is being used

## Test Verification

- During development, run focused tests for the affected behavior using `--test` or `--match`; combine related selections where practical.
- After final changes to a feature or code modification, run both full suites once from the project root: `python3 Test/run_tests.py --godot /path/to/godot --suite both --timeout 120`. Alternatively, set `GODOT_BIN` or have `godot` on `PATH`. Rerun the full suites if subsequent fixes invalidate the results. See `README.txt` for setup, selection and logging.
- Examine assertion failures, timeouts and Godot errors; a passing assertion alone does not mean the run was clean. Report the results and any existing failures or blockers explicitly.
- Assess whether each failing test reflects an unintended regression or a deliberate behavior change. Do not silently change tests to make them pass; follow the conflict-resolution guidance above and ask the user when requirements or conflicting expectations are unclear.
