---
description: "Guidance for editing card definitions in Cards/."
applyTo: "Cards/**/*.txt"
---

# Card DSL Instructions

## Authoring principles

- Treat card definitions as the source of truth for intended behavior and balance. If a card conflicts with tests or game logic, ask before changing either.
- Do not infer support from enums, old examples, or similarly named fields. Verify both parsing and execution; report unsupported behavior rather than inventing syntax or changing the card's intent.
- `CardText:` must remain last; the parser treats following lines as display text.
- Distinguish an ability's source from a selected target. A triggered or delayed ability can use its source's last-known battlefield information; selected targets must still be valid at resolution.
- Lingering is a runtime effect, never a card type. Spells create it through `CreateDelayedEffect`; a card-shaped effect display is presentation only, not a permanent or a playable card. Keep timing and cleanup on the effect rather than the display.
- Filters, timing, recipients, and numeric expressions can behave differently by context. Verify the relevant consumer and controller perspective rather than assuming a shared interpretation.

## Workflow

1. Inspect the current checkout and find the closest card example.
2. Verify syntax in `Game/scripts/CardLoader.gd`, then trace the parsed values through the relevant model and runtime. An existing card is an example, not proof that a feature works.
3. Check focused tests and add or update tests when behavior changes. Follow `.github/instructions/testing.instructions.md`.
4. Keep edits scoped to the requested card behavior. Update this guide only when navigation or durable authoring principles change; do not duplicate parser inventories here.

## Code navigation

- Parsing and validation: `Game/scripts/CardLoader.gd`.
- Filters and targeting: `Game/scripts/CardFilter.gd`, `Shared/scripts/Abilities/TargetResolver.gd`, and `Game/scripts/CardCastCoordinator.gd`.
- Effects and numeric expressions: `Shared/scripts/Abilities/EffectFactory.gd` and the relevant implementation in `Shared/scripts/Abilities/Effects/`, including `Effect.gd` and `InstructionSequence.gd`.
- Delayed effects and bindings: `Shared/scripts/Abilities/DelayedEffectAdapter.gd`, `Game/scripts/LingeringEffect.gd`, and `Game/scripts/LingeringEffectController.gd`.
- Source snapshots: `Shared/scripts/LastKnownInformation.gd` and `Game/scripts/TriggeredAbility.gd`.
- Executable examples and regression tests: `Test/ControllerTestManager.gd` and other focused tests in `Test/`.

Engine-only configuration is not automatically supported card syntax. For delayed effects, trace the DSL through the adapter to the wrapper and nested effect, including when values are bound and when targets are revalidated.
`CreateDelayedEffect` accepts `RemoveOnCapture$ True` or `False` (default `False`) to expire the effect when its bound location is captured.

`Mode$ AttackerDeclaration` fires for fighters at the declared location on the
first combat-button click, after opponent deployment. `StartAttack` remains a
legacy alias. `WouldFight` and `Strikes` fire in the second-click combat step;
`Phase$ EndOfCombat` fires during post-combat, before the capture step.
`RefreshCombat | Location$ Source | RefreshReward$ True` makes another combat
available at the source location and adds one win-reward charge. Omit
`RefreshReward$` or use `False` to leave charges unchanged.
`Condition$ Controller.FightsWonThisTurn>=3` checks the source controller's
fight-win count when the trigger fires; numeric comparisons support integers.
`Mode$ Phase | Phase$ FightWon` triggers for a creature that participated in
its controller's winning fight, including one that dies in that fight. Its
ability joins the post-combat stack after state-based actions.

Non-targeted player choices occur at resolution; their counts are exact unless
a range is explicitly specified. Check `CardLoader.gd`, `Effect.gd`, and
`InstructionSequence.gd` for supported syntax and behavior.
For supported explicit targets, bind count constraints at selection and
revalidate the selected cards at resolution.
