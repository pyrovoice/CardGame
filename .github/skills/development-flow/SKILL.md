---
name: development-flow
description: "Coordinate CardGame implementation and proportionate verification, with one final parallel test and professional-review checkpoint."
---

# Development flow

## One coordinator, proportionate work

The current assistant coordinates the task. The Development Orchestrator agent
is an optional entry point, not another mandatory handoff.

- Establish the requested outcome, current checkout, applicable instructions,
  and relevant existing changes once. Revisit only when new evidence requires it.
- Read narrow relevant ranges; do not repeatedly survey the repository or
  re-explore a specialist's assigned trace.
- Implement small or straightforward changes directly. For substantial
  independent work, delegate a bounded objective to Engine Dev, Card Designer,
  or Card Game QA only when the separate context is useful.
- Assign explicit, non-overlapping write ownership, necessary context, and a
  stop condition. Specialists report integration needs to the coordinator,
  without launching their own teams.
- Parallelize genuinely independent work. A test author may work concurrently
  with an implementer only when the behavior/API is agreed and files do not
  overlap. Do not parallelize a real dependency or invent work to occupy agents.
- Documentation-only changes and direct explanations need no gameplay tests.
  Simple changes whose evidence fits a direct review need no reviewer handoff.
  Use the dedicated security-review workflow for explicit vulnerability reviews.

## Development checks

Add a few behavior-level regressions for changed behavior, not broad coverage
work. Run an affected canonical suite during development only to answer a
concrete uncertainty or diagnose a failure. Do not run full suites after every
edit, specialist handoff, or status update.

Use only the exact standalone commands in the repository-wide Test Verification
section. Do not vary flags, paths, wrappers, or argument order.

## Final checkpoint: tests and review in parallel

After production changes, tests, and directly related documentation are
integrated, establish a final code checkpoint (HEAD plus dirty diff/content
identity, including relevant untracked files). No agent may edit code under
validation.

For substantive changes, or when the user requests independent review, start
these independent checks concurrently where tools permit:

1. **Tests:** one owner runs the canonical combined controller/view suites once.
   The coordinator can run this command directly; do not launch QA merely to
   execute a command. Assign QA when test-specific investigation is also needed.
2. **Professional review:** one read-only Code Reviewer, or an available
   equivalent review agent, examines the final change and connected contracts
   for correctness, architecture, duplication, maintainability and failure
   paths. Give it acceptance criteria and the revision, not a prescribed
   conclusion. Do not launch several reviewers for the same scope.
3. **Coordinator:** perform independent integration work such as applicable
   diagnostics, whitespace checks and the bounded Sonar applicability check.
   Do not duplicate the reviewer's investigation.

For a small change that does not justify delegation, perform a direct review
and report it as such. If parallel execution or a review agent is unavailable,
use the available checks and report the limitation; do not claim independent
review.

## Integrate results once

- Reuse a specialist's results when they match the final content. A parent
  rerun adds no evidence merely because a different agent invokes the command.
- Inspect engine errors, timeouts and discovery/process failures, not just
  assertion counts. A reviewer finding is evidence to assess, not permission
  to change requirements or silently rewrite expectations.
- If a finding requires a fix, end the checkpoint, make the bounded fix, and
  re-establish content identity. Rerun invalidated checks: behavior-changing
  code requires combined suites again; a documentation-only edit does not.
  Send the same reviewer the narrowly affected follow-up when useful instead
  of restarting a full review team.
- Report the outcome, checks actually run, unresolved findings and unavailable
  verification concisely. These instructions coordinate work; they do not
  automatically run tests, install tools, deploy, or enforce host scheduling.
