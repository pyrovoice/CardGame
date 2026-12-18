---
description: "Card definition DSL syntax, effect parameters, and structure for text files in Cards/ directory."
applyTo: "Cards/**/*.txt"
---

# Card DSL Instructions

## Principles

- Card definitions in `Cards/` are the source of truth for their intended behavior and balance. If a test or game logic contradicts a card, ask the user before changing either.
- Inspect the current parser, runtime and relevant tests before designing or changing a card. Do not assume that a field, filter, keyword or effect exists because its name appears in an enum or an old example.
- Do not use `Game/scripts/AbilityParser.gd`: the real parser is `Game/scripts/CardLoader.gd`.
- If the requested card cannot be expressed with supported syntax, surface the gap rather than inventing syntax or silently changing the card.
- Update this guide when the source locations or authoring rules change, not to duplicate inventories maintained by the engine.

## File format

Cards are line-based `Key:Value` files. `CardText:` must be last: the parser treats all following lines as display text. Look at a comparable card in `Cards/` for an example, then verify its syntax against the current parser and runtime; an existing card alone does not prove a feature works.

`ManaCost:` accepts a nonnegative fixed amount followed by any number of `X` symbols (for example `1X` or `XX`). Each X uses the same chosen value. `MaxX:` optionally caps that value; omit it for no card-specific cap.

`MinX:` optionally sets a nonnegative integer minimum (default `0`), for example `MinX:1`. Both MinX and MaxX require an X mana cost, and MinX must not exceed MaxX when both are present. The minimum applies to all casts paying costs (player, Lieutenant and General), including preselected X values. Gold and Recycle costs must be affordable at that minimum; otherwise the card cannot be paid for. Without-paying-cost and admin casts bypass the minimum and additional costs and use X=0. The General's `Free` keyword only bypasses its play-count limit, not payment or MinX.

`Refresh:Mode$ LoseHeartOrArmor | ValidPlayer$ Player` reduces the extra-deck slot's refresh counter by one for each point of player heart or armor lost. `ValidPlayer$ Player` is optional; the unfiltered mode currently observes the same player losses. Other player filters and loss events are not supported. `RefreshValue:` sets the positive starting counter (default `1`). Extra-deck cards without a Refresh condition remain unavailable after being played.

`Power:X` and `Toughness:X` use the chosen X as printed base stats, before stat modifiers; a nonnegative integer coefficient may precede X (for example `2X` means 2 times X). A free cast uses X=0. Outside play they display the coefficient expression, normalized (`1X` displays as `X`). Additive expressions such as `2+X` are not supported.

`AC:$ Recycle | Amount$ 5X` adds a mandatory casting cost of five times X randomly chosen cards from the controller's applicable graveyard. `Amount$ X` and other nonnegative integer coefficients are supported; the card must have an X mana cost. Multiple Recycle costs add together. At X=0 no cards are recycled. Replaced or prevented payment events still count as paid, like sacrifice costs. Free and admin casts bypass this cost; General casts pay it.

`AC:$ CostReduction | Amount$ FightsWonThisTurn` reduces the gold cost by one per fight won this turn by the card's controller. Reductions stack, cannot reduce the cost below zero, and do not change X. A fight is won by the side dealing more actual combat damage to the location; ties have no winner. Multiple `AC:` lines are supported.

`E:$ CreateDelayedEffect | TriggerEvent$ CardDies | TriggerValid$ Creature | TriggerLocation$ Source | LingeringText$ ... | Effect$ CreateToken | TokenScript$ ...` creates a visible, repeatable effect at the spell's location until end of turn. It triggers for each creature dying there and survives capture. `LingeringText$` is the text displayed on the effect, not the full spell text.

An `EndOfTurn` delayed `AddType` may use `NumCard$ FightsWonThisTurn` and `Location$ Source` to select up to that many matching cards at the spell's location. `Choice$ Random` chooses without replacement. `LingeringRemoveOnCapture:True` on a Lingering card removes that effect when its location is captured; otherwise lingering effects persist through capture.

`TriggerDescription$ ...` on a `T:` line supplies that trigger's presentation text, even when it differs from `CardText:`. Without a nonempty description, the source's full text is shown. Source name and art are retained. `Execute$ A & B` retains separate instructions and existing stack order, but presents once per firing, before its first player-facing instruction. Countdown/durability ticks and art-only bookkeeping remain queued but do not prompt. Delayed abilities use `LingeringText$` when present, otherwise the source's full text; queued Lingering end-of-turn effects use the Lingering card's text. No additional card text is inferred or authored.

`WhenYouDo$` queues a separate triggered continuation after a successful instruction; it is presented before resolving, using the source's full text when no continuation-specific description exists. Immediate `SubAbility$` and `IfYouDo$` continuations do not add a trigger prompt. Combat-winning Lingering effects are presented only on a win, at their existing pre-capture resolution point.

`Game/scripts/CardLoader.gd`:
- `parse_card_data()` identifies card fields, repeatable keys and how they map to `CardData`. Read it alongside `Game/scripts/CardData.gd`; model variable names are not necessarily DSL names.
- `parse_abilities()`, `parse_spell_effects()` and their helpers parse ability lines, effect definitions and references.
- `_parse_effect_parameters_from_parts()` parses effect parameters. Check the effect implementation for defaults and actual behavior.

## Where to look

| Question | Source to inspect |
|---|---|
| Card types, properties and copying | `Game/scripts/CardData.gd`; `Game/scripts/CardLoader.gd` including `duplicateCardScript()` |
| Full and compact card text | `Game/scripts/CardLoader.gd` (`parse_card_data()`); `Shared/scripts/Card2D.gd` |
| Location background metadata | `Game/scripts/CardLoader.gd`; `Game/scripts/combat_zone.gd` |
| Trigger syntax and execution | `Game/scripts/CardLoader.gd` (`parse_triggered_ability()` and trigger conversion); `Game/scripts/TriggeredAbility.gd`; `Game/scripts/MatchAbilities.gd` |
| Activated abilities and costs | `Game/scripts/CardLoader.gd` (`parse_activated_ability()`, `parse_activation_costs()`); `Game/scripts/MatchAbilities.gd`; `Game/scripts/MatchPayment.gd` |
| Static stat abilities | `Game/scripts/CardLoader.gd` (`parse_abilities()`); `Game/scripts/StaticAbility.gd`; `Game/scripts/CardData.gd` (stat layers) |
| Replacement effects | `Game/scripts/CardLoader.gd` (`parse_replacement_effect()`); `Shared/scripts/Abilities/ReplacementEffects/`; `Shared/scripts/Abilities/Events/EventResolver.gd` |
| Additional costs and casting conditions | `Game/scripts/CardLoader.gd` (`parse_additional_costs()`, `parse_casting_conditions()`); `Game/scripts/MatchPayment.gd` |
| Effect names and implementation | `Game/scripts/EffectType.gd`; `Shared/scripts/Abilities/EffectFactory.gd`; the matching file in `Shared/scripts/Abilities/Effects/` and its event rule in `Shared/scripts/Abilities/Events/Rules/` |
| Effect parameters, continuations and remembered cards | `Game/scripts/CardLoader.gd` (`_parse_effect_parameters_from_parts()`); `Shared/scripts/Abilities/Effects/Effect.gd`; `Shared/scripts/Abilities/Effects/InstructionSequence.gd`; the individual effect |
| Target selection and resolution-time validity | `Game/scripts/CardCastCoordinator.gd`; `Game/scripts/MatchAbilities.gd`; `Shared/scripts/Abilities/TargetResolver.gd`; `Shared/scripts/Abilities/Effects/InstructionSequence.gd` |
| Filters and conditions | `Game/scripts/CardFilter.gd`; `Game/scripts/GameUtility.gd` (`parseCriteria()` and `matchesCardDataCriteria()`); the relevant parser and runtime caller. Different contexts can use different filter dialects. |
| Keywords | `Shared/scripts/Keywords/KeywordRegistry.gd` and individual files in `Shared/scripts/Keywords/`. Some keywords are handled outside the registry; search their consumers too. |
| Zones, location queries and display values | `Shared/GameZone.gd`; `Game/scripts/GameData.gd`; `Shared/scripts/Abilities/Effects/Effect.gd` |
| General card timing, location choice and Free | `Game/scripts/CardLoader.gd`; `Game/scripts/OpponentAI.gd`; `Game/scripts/GameData.gd` |
| Lingering cards and combat outcomes | `Game/scripts/MatchRuntime.gd`; `Game/scripts/CombatController.gd`; `Game/scripts/TurnCoordinator.gd` |
| Existing behavior and edge cases | `Test/ControllerTestManager.gd`; `Test/ViewTestManager.gd`; relevant real card files in `Cards/` |

`EffectType.gd` includes identifiers that are not executable card effects. Check the factory **and** runtime path before relying on one; internal event types are not automatically standalone card instructions.

## Combat keywords

`K:Survivor` makes a creature lose Survivor instead of being sacrificed during location capture. Other sacrifices are unaffected.

`K:Trample` makes a blocked creature's excess combat damage damage the opposing location life through the normal combat-damage event pipeline. Excess is the strike's actual damage to its intended blocker after replacement/prevention, minus that blocker's remaining toughness immediately before damage (including health already lost, floored at zero). Prevented, redirected and non-damage hits do not overflow; unrelated replacement event records do not count.

A Giant deals full power to each distinct overlapping creature and calculates Trample separately for each hit. A partially blocked Giant does not also attack an empty column, and an opposing Giant spanning both columns is hit only once. When Defender intercepts an unblocked attack, both the attacker's strike and the Defender's counterstrike can Trample toward their respective opposing location life. Overflow does not create another STRIKE or attack animation.

## Validation

- Verify both what the parser accepts and what the runtime actually does, including defaults, controller/owner perspective, timing, targeting and failure paths where applicable.
- Use a focused test that loads the real card definition and exercises its behavior. Follow `.github/instructions/testing.instructions.md` and the repository's controller/view test requirements.
