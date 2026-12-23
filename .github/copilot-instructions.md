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

## Development Orchestration

- Follow `.github/skills/development-flow/SKILL.md` for proportionate implementation and verification.
- The current assistant is the orchestrator by default; do not launch another coordinator merely to delegate work. **Development Orchestrator** is an optional user-selectable entry point with the same workflow.
- Do straightforward work directly. Use **Engine Dev**, **Card Designer**, or **Card Game QA** only for bounded work that benefits from specialist context, not as mandatory sequential stages.
- Parallelize independent work with non-overlapping write ownership. Keep actual prerequisites sequential; never duplicate a delegated investigation or have multiple agents edit the same files.
- At the final code checkpoint, run the required combined suites and an applicable read-only professional review concurrently. Assign one owner per check and reuse matching results instead of repeating them in the parent.
- The orchestrator owns integration, acceptance criteria, current-content verification, and the final outcome. Subagents must receive the current checkout, bounded scope, constraints, and stop condition; they must not launch their own agent teams.

## Code Changes

- Use `multi_replace_string_in_file` when making multiple independent edits for efficiency
- Include 3-5 lines of context before and after changes in `replace_string_in_file`
- Do not announce which tool is being used

## Test Verification

- Use only these three exact commands to run tests, each as a standalone shell invocation from the project root:

  ```sh
  python3 Test/run_tests.py --godot /Applications/Godot.app/Contents/MacOS/Godot --suite controller --timeout 120
  python3 Test/run_tests.py --godot /Applications/Godot.app/Contents/MacOS/Godot --suite view --timeout 120
  python3 Test/run_tests.py --godot /Applications/Godot.app/Contents/MacOS/Godot --suite both --timeout 120
  ```

- During development, run the controller or view suite only when needed to resolve a concrete uncertainty or debug a failure; do not run it automatically after every edit or handoff. After implementation and test edits are integrated, run both suites once at the final code checkpoint, concurrently with an applicable read-only review.
- A check run by a subagent counts: do not repeat it solely to change ownership. After a fix, rerun only the checks invalidated by that fix; behavior-changing code fixes require a new combined run. Documentation-only edits do not invalidate gameplay test results.
- Preserve the exact executable paths, arguments, and argument order to keep command approvals reusable. Do not add `--test`, `--match`, `--log-dir`, environment assignments, redirects, wrappers, or chained commands. If a different test command is necessary, explain the blocker and obtain explicit user approval first; do not silently substitute another invocation.
- Examine assertion failures, timeouts and Godot errors; a passing assertion alone does not mean the run was clean. Report the results and any existing failures or blockers explicitly.
- Assess whether each failing test reflects an unintended regression or a deliberate behavior change. Do not silently change tests to make them pass; follow the conflict-resolution guidance above and ask the user when requirements or conflicting expectations are unclear.
