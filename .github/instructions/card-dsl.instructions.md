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

## Validation

- Verify both what the parser accepts and what the runtime actually does, including defaults, controller/owner perspective, timing, targeting and failure paths where applicable.
- Use a focused test that loads the real card definition and exercises its behavior. Follow `.github/instructions/testing.instructions.md` and the repository's controller/view test requirements.
