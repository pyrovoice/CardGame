---
description: "Card definition DSL syntax, effect parameters, and structure for text files in Cards/ directory."
applyTo: "Cards/**/*.txt"
---

# Card DSL Specifications

## Source of Truth Rule
- Card definition files (`.txt` files inside `Cards/Cards/`, `Cards/OpponentCards/`, `Cards/Tokens/`) are the **source of truth** for game balance and abilities.
- If test assertions conflict with card definitions, card files are assumed correct and tests must be adjusted (or clarification requested from user).

## Maintenance Rule
**All real parsing logic lives in `Game/scripts/CardLoader.gd`.** `Game/scripts/AbilityParser.gd` is dead/unused code - do not reference it.
Whenever an engine change adds/removes a supported `EffectType`, `Mode$`, keyword, condition, or cost syntax, **update this file in the same change**. This file must stay a reliable, current description of what `CardLoader.gd` actually parses - do not let it drift.

## Card File Format

Card files are parsed line-by-line as `Key:Value` pairs until the `CardText:` line (everything after is display text, and `CardText:` must be the **last** field - the parser has no other terminator for it).

```txt
Name:Stone Golem
ManaCost:2
Types:Creature Construct
Power:2
T:Mode$ WouldFight | Execute$ StoneGolemWeaken
SVar:StoneGolemWeaken$ Weaken | Affected$ Card.InFrontOfMe | TargetCondition$ Target.Power>Self.Power | Duration$ EndOfTurn
CardText:When I would fight a creature with more power than me, that creature first lose all power.
```

### Key Fields
- `Name`: Full card name.
- `Color`: Comma-separated (`Red`, `Blue`, `Green`, `Black`, `White`, `None`).
- `Rarity`: `Common`, `Uncommon`, `Rare`, `Mythic`.
- `Types`: Space-separated types (`Creature`, `Spell`, `Relic`, `Legendary`, `Token`) followed by subtypes (max 3), e.g. `Creature Construct`.
- `ManaCost`: Gold cost integer.
- `Power`: Integer combat damage (creatures).
- `Toughness`: Integer maximum life (creatures), independent of power. Remaining life is toughness minus marked damage. Existing 0/0 creatures still require marked damage to die.
- `Durability`: Integer - starting Relic durability. Any card with this set gets a universal `BeginningOfTurn` trigger (auto-attached, not written by the card author) that ticks it down by 1 **only while the card currently has the Relic type**, sacrificing it at 0.
- `Countdown`: Integer - starting Countdown charge count. Any card with this set gets a universal `BeginningOfTurn` trigger (auto-attached) that ticks it down by 1 whenever `Countdown > 0`. When it reaches 0, the engine fires a `CountdownZero` event (**while the card is still in play**, so a `T:Mode$ CountdownZero` ability on the same card can reference its own zone/location) and then sacrifices the card.
- `CardTextSmall`: Optional single-line compact hand rules text; place before `CardText:`. If absent or empty, compact hand cards show no rules text. Compact cards in play show no rules text; full cards show `CardText`. Compact text and keywords are displayed as plain text.
- `CardText`: Full rules text, possibly multiline. This must be the final field; all following lines are part of its text.

### Ability & Effect Line Prefixes
Each can appear multiple times (parsed as an array):
- `T`: Triggered ability. `T:Mode$ <Mode> | <conditions...> | Execute$ <SVarName>`
- `R`: Replacement effect. `R:Event$ <EffectTypeString> | <conditions...> | ReplaceWith$ <SVarName>`
- `A` / `AA`: Activated ability. `A:AB$ <EffectTypeString> | Cost$ <cost> | <targeting...>` (old format: `AA:$ <EffectTypeString> | Cost$ <cost> | ...`)
- `K`: Simple keyword string (e.g. `Elusive`, `Giant`, `fleeting`). No parameters - see Keywords section.
- `AC`: Additional cost to cast the card itself. `AC:$ <CostType> | ValidCard$ ... | Count N`
- `CC`: Casting condition (card can only be cast if met). `CC:$ <filter string>` (e.g. `YouCtrl+Grown-up`)
- `SVar`: Named effect definition referenced by `Execute$`/`ReplaceWith$`. `SVar:<Name>$ <EffectTypeString> | param1$ value1 | param2$ value2`

Multiple `Execute$` effects can be chained on one `T:` line with `&` (e.g. `Execute$ EffectA & EffectB`) - this creates one `TriggeredAbility` per effect.

### Syntax Rules
- `Pump` uses independent `PowerBonus$ N` and `ToughnessBonus$ N` parameters. Omitted bonuses are zero; +N/+N effects must specify both. Legacy `Pow$` means power only. `Weaken` subtracts these bonuses; with neither specified it removes the target's current power only.
- `S:AB$ Pump | PowerBonus$ 1 | CountValid$ <filter>/<filter>` grants the source +1/+0 per other matching friendly creature in its combat row, dynamically. `ToughnessBonus$` is also supported. Each card is counted once across `/` alternatives; Camp and other locations do not count.
- Filters support `Power>N` and `Toughness>N` in trigger/payment filters, and `Power.N`/`MinPower.N`/`MaxPower.N` and `Toughness.N`/`MinToughness.N`/`MaxToughness.N` in selection criteria. Comparisons support `Target.Toughness`/`Self.Toughness`; numeric remembered formulas support `Card.Remembered.Toughness`.
- Offensive and Defensive are no longer keywords; encode their bonuses as power/toughness stats or explicit stat effects.
- Parameters within a line are separated by ` | `.
- Most parameters use `Key$ Value`; a few legacy ones use `Key ` (space, no `$`) - see Costs below.
- Consult `Game/scripts/EffectType.gd` for the authoritative enum/string list, and `Game/scripts/CardLoader.gd` for how each prefix is actually parsed.

## Triggered Abilities (`T:`)

`Mode$` values (maps to `TriggeredAbility.GameEventType` via `TriggerType`):

| Mode$ | Fires when |
|---|---|
| `CardEnters` | Any card enters a battlefield zone (filter with `ValidCard$`, `Origin$`, `Destination$`) |
| `CardPlayed` | A card is played from hand |
| `StartAttack` | A card attacks (moves into a combat zone) |
| `ChangedZone` | Any zone change (use `Origin$`/`Destination$` to filter) |
| `Phase` | Phase boundary - requires `Phase$ BeginningOfTurn`, `Phase$ EndOfTurn`, or `Phase$ EndOfCombat` |
| `Strikes` | The card deals a combat strike |
| `CardDies` | A card moves from battlefield to graveyard |
| `WouldFight` | Before strikes at a location |
| `Rests` | A creature rests in its Camp |
| `CardHealed` | Damage is removed by a healing event |
| `DamageTaken` | A creature receives positive applied damage (combat or effect); `ValidCard$` filters the victim, and `Card.Self` restricts it to this copy. Zero, prevented, or fully replaced damage does not fire. Queued abilities survive lethal damage and resolve for the ability's controller at trigger time, not the damage source or card owner. |
| `CardChanneled` | A card is channeled from the player's hand |
| `CountdownZero` | This card's own `Countdown` counter just reached 0 (fires before it's sacrificed) |
| `SubtypeAdded` | An `AddType` effect adds a subtype the card did not already have; filter with `ValidCard$` and `Subtype$` |

Common trigger conditions (all optional):
- `Subtype$` - exact added subtype for `Mode$ SubtypeAdded`, e.g. `Grown-up`. Trigger definitions do not add visible rules text; use `CardText:` and optionally `CardTextSmall:`.
- `ValidCard$` - filter string (see Filter Syntax below); `Card.Self` restricts to the card's own copy.
- `Origin$` / `Destination$` - zone filter strings (`Battlefield`, `Hand`, `Graveyard`, `Deck`, `Combat`) for zone-change triggers.
- `TriggerZones$` - which zones the ability is "live" in (defaults to `Battlefield`, i.e. battlefield + combat zones).
  A channeled card's own `CardChanneled` trigger checks its hand of origin.
- `ExhaustsOnUse$ True` / `False` - whether this trigger exhausts when queued (case-insensitive; default `True`, refreshing between turns). Invalid values warn and leave the setting unchanged. `False` allows every matching event to queue it, including multiple events before resolution. Applies to each ability produced by a chained `Execute$`. The card's `Exhaust` keyword overrides this setting and makes abilities exhaust until Rest.
- `Phase$` - `BeginningOfTurn`, `EndOfTurn`, or `EndOfCombat` (only for `Mode$ Phase`).
- `Condition$` - an extra boolean check, evaluated by `AbilityManager.evaluateCondition()`. Format: `Self.<Property>+<Timing>`, e.g.:
  - `Self.Attacked+ThisTurn`
  - `Self.Fought+ThisCombat` (at `Phase$ EndOfCombat`: this creature was in either
    frontline when that location's combat resolution began; still counts after
    returning to Camp, even without an opposing creature or damage dealt)
  - `Self.IsType+Relic` (or `Creature`/`Spell`/`Legendary`/`Token`)
  - `Self.HasCountdown+Active` (true while `Countdown > 0` - used internally by the universal Countdown trigger; `Timing` is unused filler, kept only for format consistency)
  - `Self.AloneAtLocation+Now`
  - `Target.Power>Self.Power` (comparison conditions also support `Cost`)
  - Unknown properties and targets are rejected with a warning.
- `Execute$` - the `SVar` name whose effect runs when the trigger fires.

## Replacement Effects (`R:`)

`R:Event$ <EffectTypeString> | <conditions> | ReplaceWith$ <SVarName>`
- `Event$` must be a valid `EffectType` string (e.g. `Death`) - this is the event being intercepted, not a `Mode$` value.
- `Channel` intercepts channeling from hand; `RecycleCard` intercepts each graveyard card recycled by a `Recycle` effect. Neither is a `MoveCard` event.
- `CreateToken` events use an in-place parameter modifier (`ReplaceTokenEffect`); every other event is a full substitution - the original event is cancelled and the `ReplaceWith$` SVar chain runs instead (`ReplaceEventEffect`).
- `CreateToken` without `Destination$` creates tokens in their owner's Camp at
  the creator's battlefield (its last battlefield for death triggers, or the
  battlefield where a spell was cast). Sources with no battlefield use the
  leftmost location. Explicit destinations override this default.
- `ActiveZones$` restricts when the replacement is live (default `Any`).
- `ValidCard$` / `ValidToken$` further restrict what the replacement applies to.

## Activated Abilities (`A:` / `AA:`)

`A:AB$ <EffectTypeString> | Cost$ <cost string> | ValidCards$ <filter> | <effect params...>`

Repeated `Cost$` fields on one activated ability are mutually exclusive payment options. The first is the base cost; later costs are alternatives. When an alternative cost is selected, effect parameters named `Alternative<Name>$` override the matching `<Name>$` parameter (for example, `AlternativeAmount$ 2` overrides `Amount$ 1`). If a sacrifice selection satisfies multiple branches, the later matching branch is preferred.

Cost string formats (new, preferred):
- `T` - tap self.
- `Sac<N:filter>` - sacrifice N cards matching `filter` (controller is injected automatically relative to the activating card).
- `SacHere<N:filter>` - sacrifice N distinct cards matching `filter` from either side's Camp or combat row at this card's location.
- `Might>N` in a card filter - match creatures with power strictly greater than N (for example `Might>3` matches power 4+).
- Space-separated to combine, e.g. `T Sac<1:Card.Creature>`.

Old cost format (still parsed, `+`-separated): `Sac.Self`, `Pay.N`, `Tap.Self`.

- `ValidCards$` - targeting filter for the ability's effect (stored in `targeting_requirements`, not `effect_parameters`).
- `Activator$ Any` - allow the current player to activate an opponent-controlled card through the current player interface. It does not add opponent-AI activation behavior.
- Fields such as `KW$`, `Duration$`, `Amount$`, `PowerBonus$`, `NumCards$`, and `NumTarget$` are parsed into `effect_parameters` by `CardLoader.gd`.
- Activated `Pump` abilities select one creature before paying costs. Use `ValidTargets$ Creature | PowerBonus$ 1 | Duration$ EndOfTurn`; `Cost$ Sac<1:Self>` sacrifices the source without losing the selected target.
- An alternative branch can override any matching effect parameter with `Alternative<Name>$`, e.g. `Amount$ 1 | AlternativeAmount$ 2`.

## Additional Costs (`AC:`) and Casting Conditions (`CC:`)

- `AC:$ SacrificePermanent | ValidCard$ <filter> | ValidCardAlt$ <filter> | Count N | AddReduction N` - pay by sacrificing a permanent instead of/alongside gold.
- `AC:$ Replace | ...` - the "Replace" alternative-casting mechanic (see `CardPaymentManager.gd`).
- `CC:$ <filter string>` - the card cannot be cast at all unless a card in play matches this filter (e.g. `YouCtrl+Grown-up`).

## Effects (`SVar:` target of `Execute$` / `ReplaceWith$`)

`SVar:<Name>$ <EffectTypeString> | param1$ value1 | param2$ value2`

### Implemented effect types (valid as `Execute$`/`ReplaceWith$`/`AB$` targets)
`DealDamage`, `RedirectDamage`, `Heal`, `Pump`, `Weaken`, `Destroy`, `Draw`, `CreateToken`, `CreateCard`, `Cast`, `CreateDelayedEffect`, `AddType`, `AddKeyword` (alias `PumpAll`), `ChangeArt`, `MoveCard`, `SwitchPositions`, `Sacrifice`, `RemoveCardFromPlay`, `Draft`, `AddGold`, `Recycle`, `Channel`, `ReduceCost`, `RaiseCountdown`.

`RedirectDamage` selects one creature for an activated ability; damage to it is redirected to the activating card until end of turn, or until either card leaves play. Use `ValidTargets$ Creature` and `Duration$ EndOfTurn`.

`ChangeArt` permanently changes the selected cards' artwork without changing their identity or stats. Use `Target$ Self` or normal target/affected parameters and `Art$ <image name>` (without extension). Images are loaded from `Assets/CardArts/`, trying `.png`, `.jpeg`, then `.jpg`. Example: `SVar:GrowupArt$ ChangeArt | Target$ Self | Art$ Punglynd Child grownup`.

`Channel` uses selected targets, `Defined$ Self`, or `Affected$ Card.Remembered`; only cards in the player's hand can be channeled, and each successful channel consumes a use and grants one gold. `RecycleCard` is the internal per-card event emitted by `Recycle`, not a standalone graveyard selection instruction.

`RelicDurabilityTick` and `CountdownTick` exist but are **auto-attached by the engine** (via `Durability:`/`Countdown:` fields) - never write these as `Execute$` targets yourself.

### Declared but NOT implemented (will `push_error` "Unknown effect type" if used)
`Bounce`, `Exile`, `Mill`, `Discard`, `Search`, `Shuffle`, `Death` (only usable as an `R:Event$` target, never as `Execute$`). Flag these to the user if a card design needs one - it requires new engine work first.

### Common effect parameters
- `Affected$` - resolves a pre-selected set of cards instead of normal targeting. Values include `Card.Remembered`, `Card.InFrontOfMe` (overlapping combat columns) and `Card.PlayerCreaturesAtSourceLocation` (`Destroy` only; player-controlled creatures in both sides' Camps and combat rows at the source's location).
- `TargetCondition$` - filters affected cards using a condition such as `Target.Power>Self.Power`.
- `ValidTargets$` - targeting filter string requiring player/AI target selection.
- `Targets$` - (internal) pre-resolved target array; not written by card authors.
- `Duration$` - `Permanent`, `EndOfTurn`, or `WhileSourceInPlay`.
- `Choice$` - `Random` (default) or `Player`.
- For `AddType` with `ValidCard$`, `Choice$ Player` selects `NumCard$` matching in-play cards (limited by availability). It is mandatory by default; `Optional$ true` or `Mandatory$ false` allows zero through that many and requires explicit confirmation, even with one eligible card. Confirming zero or pressing Cancel declines the instruction; no eligible cards fails it without a prompt. Either runs `AlternativeResolve$` or `IfYouDont$` if specified. Match/session cancellation instead cancels resolution without a fallback.
- `NumCard$` / `Amount$` / `NumDamage$` / `PowerBonus$` - numeric parameters; most accept either a literal int or the formula string `Card.Remembered.Power`.
- `subAbility$` / `followUp$` / `ifPaid$` - chain another SVar effect after this one resolves (aliases of the same mechanism).
- `IfYouDo$` / `WhenYouDo$` / `IfYouDont$` - continue immediately on success, queue on success, or continue on failure/decline, respectively.
- `AlternativeResolve$` - substitute a different SVar if the instruction fails or is declined, including when `can_execute()` fails or no events are produced. Match cancellation does not trigger the fallback.

## Filter / Criteria Syntax (`ValidCard$`, `ValidTargets$`, etc.)

AND via `+`, OR via `/`, e.g. `Creature+YouCtrl+NonToken/Creature+Grown-up`.

Supported tokens: `Card` (always true), `Creature`/`Instant`/`Spell`/`Sorcery` (type checks), `YouCtrl`/`OppCtrl`, `Token`/`NonToken`, `HasReplace`, `Cost.N`. Any other bare token is treated as a subtype check (e.g. `Goblin`, `Grown-up`).

For `AddType`'s `ValidCard$` selection, `Name<Full Card Name>` matches the exact name case-insensitively and `!` negates a single criterion (e.g. `!Grown-up`). `SourceCtrl` matches the source card's controller; without a source it matches nothing. `YouCtrl` and `OppCtrl` remain absolute player and opponent control, respectively.

## Keywords (`K:`)

Implemented in `Shared/scripts/Keywords/KeywordRegistry.gd`: `Corrupted`, `Elusive`, `fleeting`, `Recycle`, `Defender`, `Exhaust`. `Giant` is checked directly via `CardData.get_combat_size()`, not through the keyword registry.
`Elusive` is detected from `CardText` substring matching rather than an explicit `K:` line (for backward compatibility) - new keywords should prefer an explicit `K:` entry.

## Known Engine Gaps (confirm before relying on these in a new card)
- `Bounce`/`Exile`/`Mill`/`Discard`/`Search`/`Shuffle` effect types are unimplemented stubs.
- `Activator$ Any` permits player-side activation of opponent-controlled cards, but does not add opponent-AI activation behavior.
