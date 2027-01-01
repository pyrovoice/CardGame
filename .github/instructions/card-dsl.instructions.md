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
- Filters share `CardFilter` across targeting, off-board selection, costs, and replacements. Controller perspective and candidate ownership remain explicit inputs; verify the relevant consumer rather than assuming player ownership.
- Executable DSL is validated atomically: unsupported effects, fields, conditions, effect origin/destination zones, malformed costs, and missing or cyclic SVar references reject the card with a contextual error. Printed rules text is not executable validation.
- An instruction supports one continuation and one fallback; chain SVars for successive steps instead of combining continuation aliases.

## Workflow

1. Inspect the current checkout and find the closest card example.
2. Verify syntax in `Game/scripts/CardLoader.gd`, then trace the parsed values through the relevant model and runtime. An existing card is an example, not proof that a feature works.
3. Check focused tests and add or update tests when behavior changes. Follow `.github/instructions/testing.instructions.md`.
4. Keep edits scoped to the requested card behavior. Update this guide only when navigation or durable authoring principles change; do not duplicate parser inventories here.

## Code navigation

- Parsing and validation: `Game/scripts/CardLoader.gd` and `Game/scripts/CardDslValidator.gd`. Executable effect support comes from `Shared/scripts/Abilities/EffectFactory.gd`, not the effect enum alone.
- Filters and targeting: `Game/scripts/CardFilter.gd`, `Shared/scripts/Abilities/TargetResolver.gd`, and `Game/scripts/CardCastCoordinator.gd`.
- Effects and numeric expressions: `Shared/scripts/Abilities/EffectFactory.gd` and the relevant implementation in `Shared/scripts/Abilities/Effects/`, including `Effect.gd` and `InstructionSequence.gd`.
- Delayed effects and bindings: `Shared/scripts/Abilities/DelayedEffectAdapter.gd`, `Game/scripts/LingeringEffect.gd`, and `Game/scripts/LingeringEffectController.gd`.
- Source snapshots: `Shared/scripts/LastKnownInformation.gd` and `Game/scripts/TriggeredAbility.gd`.
- Executable examples and regression tests: `Test/ControllerTestManager.gd` and other focused tests in `Test/`.

Engine-only configuration is not automatically supported card syntax. For delayed effects, trace the DSL through the adapter to the wrapper and nested effect, including when values are bound and when targets are revalidated.
`T:Mode$ Phase | Phase$ BeginningOfTurn | Execute$ ForestColor` uses the normal
beginning-of-turn event (not `Mode$ TurnStarted`).
`SVar:ForestColor$ AddColor | Defined$ Self | Colors$ Blue,Red,White | Choice$ Random`
permanently adds one randomly selected currently absent color to the source.
`Colors$` requires a nonempty comma-separated list of `Blue`, `Black`, `Green`,
`White`, or `Red`; invalid or empty entries reject the whole card. Duplicate
entries do not weight the choice. Only `Defined$ Self`, `Choice$ Random`, and
`Duration$ Permanent` (the default) are supported; other selectors, choice
controls, and durations are rejected. Effective colors, including in-play
`AllColors`, are excluded when the event applies, after replacements; an empty
eligible set does nothing. The source must still be live in its permitted source
zones when resolving, including after replacements; last-known information alone
cannot receive a color. Gained base colors survive turns and all zone changes.
Prefer `K:Elusive`; a standalone `Elusive` line in `CardText` is also recognized for legacy cards. Other mentions of the word do not grant the keyword.
`CreateDelayedEffect` accepts `RemoveOnCapture$ True` or `False` (default `False`) to expire the effect when its bound location is captured.
`CancelTrigger$ EndOfTurn` adds a separately queued end-of-turn trigger that removes
that particular lingering effect if it is still present. Its primary trigger must
not be `EndOfTurn`. Use `Lifetime$ Once` to avoid separate silent turn cleanup.
Its `TriggerValid$` controller criteria (`YouCtrl`, `OppCtrl`) use the lingering effect's registered controller, not the source card's owner or later controller. Death candidates use their battlefield exit snapshot.

`Mode$ AttackerDeclaration` fires for fighters at the declared location on the
first combat-button click, after the formation is committed. `StartAttack` remains a
legacy alias. `WouldFight` and `Strikes` fire in the second-click combat step;
`Phase$ EndOfCombat` fires during post-combat, before the capture step.
For a delayed effect that resolves after the next combat regardless of outcome,
use `TriggerEvent$ CombatCompleted | TriggerLocation$ Source | Lifetime$ Once`;
add `ResolutionCondition$ ControllerWonCombat` to apply its effect only on a win.
`ControllerWinsCombat | Lifetime$ OnceThisTurn` instead waits for a win that turn.
`MoveCard` accepts `Camp` and `Combat` as location-relative noncombatant and
combatant selectors. At the same location these change participation, not the
card's physical zone, and do not emit zone-change events. Joining combat through
an effect requires an active combat and a free column; Elusive only constrains
the initial declaration, not later effect-driven positions.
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
`SourceValidTargets` and `ValidTgts` declare separate source and recipient roles.
Both use the same selection mechanism; the source is chosen first so recipient
counts can depend on `Card.SourceTarget.Power`.

`ReduceCost` accepts `Defined$ LastDrafted` or `Affected$ Card.Remembered`.
Its `Duration$` is `Permanent` by default, or `EndOfTurn` or `UntilPlayed`.
Until-played reductions follow each affected card across zones and turns and
are removed only when that card is successfully played. Reductions stack.
`IncreaseCost` also supports `Origin$` with `ValidCard$` and `Choice$`; its
until-played adjustments stack with reductions and are consumed after payment.
`Hand.OpponentAtLocation` selects the opposing hand at the source's location,
relative to the captured controller of a triggered ability.
`Affected$ StrongestOpponent | ValidCards$ Creature.OppCtrl | Location$ Source`
selects a highest-power opponent at resolution, not a preselected target.
`SpreadDamage` requires `Location$ Source`; `ValidCards$` selects which
creatures it can hit and defaults to `Creature.OppCtrl` for legacy cards.
Explicit filters may select creatures controlled by either side. Controller
filters use the ability controller captured when the ability triggered. Any
unassigned damage goes to that opposing location's life.
`MoveCard | Strongest$ True | Location$ Source` selects a random highest-power
opponent matching `ValidCards$` at the source's location. Use
`Destination$ Hand.TargetController` to move it to its controller's hand.

Unless a card specifies otherwise, sacrifices are creatures controlled by the
paying player and can come from any location.
An explicit controller filter such as `Card.OppCtrl` overrides that default.
`Count N` requires exactly N sacrifices; `MinCount N` allows N or more.
Static sacrifice-cost restrictions are checked before payment begins. Once payment
starts, replacements may prevent part of it; pay as much as possible and treat
the cost as paid. Paid-card characteristics are captured before replacements.
`Power:2*Paid.Sacrifices` and `Toughness:2*Paid.Sacrifices` apply permanent
entry modifiers based on the number paid. X-based stats likewise gain permanent
entry modifiers from the paid X. Cards display their current stats in every zone,
including zero before those modifiers are gained.
An effect with `ForEach$ Paid.Sacrifices.Colors.Red` resolves once per paid
sacrifice with that effective color, re-evaluating affected cards each time.
The same selector supports Green, Blue, White and Black, and the Replacements
and Recycled payment collections. Each repetition makes its own resolution-time
choices; those choices may select the same card in different repetitions.
Targeted repetitions choose targets independently when their effect is queued,
and different repetitions may target the same card. A spell or activated ability
cannot choose repeated targets based on its own payment: use a separate triggered
or `WhenYouDo` effect after the relevant action has completed. Do not preview
unresolved payment or effect outcomes to select targets.

Sacrifice costs use one normalized `Sacrifice` instruction with `target`,
`count`, `location`, and `controller` parameters. `Sac<Self>` sacrifices the source;
`Sac<N:Filter>` selects N matching battlefield cards controlled by the source's
controller. `SacHere<N:Filter>` is a legacy alias that sets `location: Source`
and `controller: Any`. Casting and activation share candidate validation,
disjoint payment planning, and selection; `Self` is implicit rather than a prompt.
Repeated activation `Cost$` fields are alternatives. When selected cards do not
distinguish different payments, the player explicitly chooses one. Equivalent
payments retain the last matching branch for subtype-based upgrades.
