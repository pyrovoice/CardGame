# Ability effects

Abilities select targets and pass parameters to an effect. `create_events()`
returns an ordered, typed array of plain `GameEvent` instances. Simple effects
can use `Effect.new(event_type)` and inherit event construction. Keep subclasses
for operation-specific selections, validation, target expansion or multi-event
instructions; presentation-only subclasses can inherit the generic builder too.
Event construction must not change game state.
Preselected targets do not bypass instruction conditions such as `IfAlive`.

`GameEvent` holds type, parameters, original source, resolving owner and outcome;
it has no `resolve()` or `apply()` methods. Each `Game` owns an `EventResolver`.
All ability and system events enter `game.event_resolver.resolve(event, game)`.
The resolver owns normalization, replacement eligibility and lineage, substitution
chains, outcome aggregation and the event resolution boundary. It routes the
operation to a handler under `Events/Rules/`; handlers own operation-specific
rules and mutations, not the controller or the event data.

Each resolution gets a fresh `EventRule` instance holding execution state and
the pending event. Handlers snapshot requested values before replacements, then
read the final parameters when applying the operation. Nested operations return
through the same resolver and inherit lineage. Completed events cannot be
resolved a second time. Unsupported types report an explicit failure.
`InstructionSequence` runs normal instructions, replacement instructions and
fallbacks through the same validation, selection, outcome and continuation path.
`Effect.resolve()` delegates to that sequence before releasing queued triggers.

`Game.resolve_effect()` owns the resolution scope for every effect, including
skipped effects, fallbacks and immediate follow-ups. When the outer scope closes,
the controller settles state-based actions before resolving queued triggers.
Each queued effect gets its own scope and state check before the next trigger.
Events never call state-based checks themselves. Standalone system events request
a check through the same coordinator after their entire replacement chain finishes;
event batches defer it until the batch ends. Explicit requests made inside a scope
are deferred too. State checks are non-reentrant and repeat while relevant state
changes, so replacement damage cannot restart an unfinished death, but newly lethal
creatures are processed before triggers. An unchanged, prevented death does not
cause an endless retry.

An event can represent a group operation, such as creating several tokens, or an
individual operation, such as healing one creature. Movement events carry origin,
destination and cause so general movement replacements and cause-specific
replacements can inspect the same operation.

Countdown tick and raise operations use the shared `CountdownRule` and numeric
replacement contract. Automatic Countdown triggers are recreated once per card
copy and, like durability ticks, do not exhaust. At zero, custom triggers resolve
while the card is still in play; its deferred sacrifice then uses the same movement
resolver and inherited context/lineage. Triggers from each sacrifice resolve before
the next pending sacrifice.

`Destroy` builds per-card movement events with `Cause: Destroy`; destruction,
death and movement replacements inspect those events. Location-bound destruction
and `SacHere` costs include both Camps and combat rows of that location, never
another location. Repeated activated `Cost$` branches remain mutually exclusive:
the last payable branch matching the selected distinct cards wins.

## Drawing and searching

Opening-hand, turn-start, Lieutenant and ability draws share one pipeline:

1. A `DrawStage: Instruction` event carries the requested `Amount`.
2. Instruction replacements modify the quantity or replace the entire instruction.
3. Each card is then its own `DrawStage: Card` event, with independent replacements.
4. An unreplaced individual draw moves the current top card to hand and emits
   exactly one contextual draw notification.

The view collects successful presentation outcomes until the resolution boundary,
then groups compatible events by type. Deck-to-hand outcomes animate together,
including draws created by replacements; canceled draws have no animation. Damage,
healing, power changes and position-switch text are presented in separate type
groups. Rules and notifications retain their original resolution order. Pending
presentation is also flushed before an interactive card selection.
Other movement and card-creation animations still run in their existing handlers.

`Event$ Draw` replacements default to the Card stage. Use
`DrawStage$ Instruction` on a replacement to intercept the whole instruction.
Quantity modifiers use an in-place `Type$ Multiply` or `Type$ Add` and `Amount$`:

```text
R:Event$ Draw | DrawStage$ Instruction | ReplaceWith$ Twice
SVar:Twice$ Draw | Type$ Multiply | Amount$ 2
```

The same numeric replacement handles explicit `Parameter$` fields on other
events, without substituting a new event:

```text
R:Event$ DealDamage | ReplaceWith$ Twice
SVar:Twice$ DealDamage | Parameter$ NumDamage | Type$ Multiply | Amount$ 2
```

Each rule declares its supported numeric fields and defaults through
`numeric_parameters(type)`. Fields include `Amount`, `NumDamage`, `PowerBonus`,
`tokens_to_create` and `NumCard`, but only on operations that consume them.
Draw quantity modifiers require the Instruction stage; individual Card draws
do not accept quantity changes. Modifier amounts must be nonnegative integers;
incompatible fields, unknown operations and noninteger amounts are rejected. Modifiers
compose in replacement order and retain shared `ValidCard`/`ValidToken`
eligibility. Existing instruction-stage Draw modifiers without `Parameter$`
continue to target `Amount`. Existing `Type$ AddToken` token syntax is unchanged.
Custom registered rules can declare the same numeric contract.

For example, drawing three with this modifier produces six independently
replaceable draws. Replacements finish before the next top card is chosen; a
prevented draw does not consume or skip that card. Each sibling inherits the
instruction's lineage independently. Replacements still apply to draw attempts
with an empty deck. Triggers and state-based actions wait for the full instruction.
Results count actual completed draws, not the requested quantity or replacement
operations such as gaining gold. Cause (`OpeningHand`, `TurnStart`, `Effect` or
the originating movement cause), source, owner and Lieutenant role are preserved.

A non-search movement of the current top card from any deck to any hand enters
this same draw pipeline. Moving a non-top card is not a regular draw. **Searches
are never draws**, even when selecting the top card: use `Cause$ Search` on
MoveCard effects or `"Search"` as the controller movement cause. Player-choice
deck movement (`Choice$ Player`) is automatically classified as a search.
Searches still allow movement replacements and animations, but never use draw
replacements, quantity modifiers or draw notifications.

## Resolution context

`ResolutionContext` explicitly carries remembered cards, previous outcomes,
replacement lineage and resolving ownership. Immediate continuations share it;
separate effects of one spell share a spell-local context. Independent instructions
do not share memory. Queued continuations snapshot their context and target arrays
at enqueue time, without deep-copying cyclic DSL definitions.
Draw-generated movement events also snapshot the enclosing context, so movement
replacements can read remembered cards and previous outcomes without affecting
sibling draws.

Replacement chains keep the original source, including `null` for source-free
system events. `eventOwner` independently identifies the player resolving the
event (`GameEvent.Owner.PLAYER`, `OPPONENT`, or `UNASSIGNED`). It defaults to the
source card's owner, not its controller; source-free single-card events default
to the affected card's controller. Automatic draws explicitly use the drawing
player. Replacement providers do not become the source or owner implicitly.
Replacements can change `eventOwner` in the pending parameters. Replacement
children inherit that owner, and owner-relative destinations and resources use
it without overwriting explicit destination redirections. `eventOwnerRole`
routes opponent resources and draws to a Lieutenant; changing sides clears
an inherited role unless the replacement supplies another role. Immediate and
queued effect continuations inherit their effect's ownership, while independent
triggered abilities use their own source's owner.

`Defined$ ReplacedCard` in
`RemoveCardFromPlay` refers instead to the card affected by the replaced event;
that context is carried through its sub-abilities. A full replacement executes
its instruction through the shared sequencer within the enclosing event scope.
The resolver carries
the replacements already applied to a lineage; sibling replacement events
inherit the parent lineage independently. Triggers wait for the full chain.
Eligibility queries have no exhaustion side effects. Replacements apply in
deterministic registration order, and only the selected replacement consumes its
owning ability. `Card.YouCtrl` and `Card.OppCtrl` filters are relative to the
replacement provider's controller, including pending token creation.
Replacement card and token filters evaluate every `+`-separated criterion as
an AND condition. Shared card criteria handle types, subtypes, names, costs and
power; replacement-specific handling supplies provider-relative control, Self,
Other and actual or pending token status. `Creature.Goblin` retains its compound
type/subtype meaning, and `!` negates a criterion. Malformed numeric filters and
unsupported dotted syntax report an error and do not match, including under
negation. Bare subtype names remain valid shared filter syntax.
Operations requiring an owner report an error if it is unassigned. Operations
requiring an original source, including casting, Self-based actions and delayed
abilities, reject source-free construction rather than inventing a source.

`OperationResult` exposes typed statuses: `COMPLETED`, `REPLACED`, `PREVENTED`,
`DECLINED` and `FAILED`. The first two count as success. Prevention means an
operation was explicitly stopped; decline means selection was cancelled;
failure includes unavailable instructions and missing mandatory targets.
Skipping an optional draft reports `DECLINED`; a successful `AlternativeResolve`
still substitutes for that declined instruction.
An event records its outcome and the operations actually performed.
Effects aggregate those records across the preceding sub-ability chain and pass
them to the next step as `PreviousResult`. `IfYouDo$` runs its SVar immediately
when all preceding steps succeeded; `WhenYouDo$` queues it as a triggered
continuation; `IfYouDont$` runs it when a preceding step failed or was declined.
Replacement SVar chains use the same instruction sequencer,
including steps that cannot execute or construct no events. Their queued
continuations preserve the replacement lineage, remembered cards, resolving
owner, original source, `ReplacedCard` and accumulated `PreviousResult`.
Queued operations are not included in the original event's completed records.
An event successfully replaced by another completed event counts as successful.
`SubAbility$` remains unconditional except for the existing draft and recycle
success-only behavior. `PreviousResult.Damage` sums actual damage events;
`PreviousResult.LastAmount` reads the last operation's recorded amount.
Casting reports whether the card was actually played, preserves spell targets
when payment is skipped, and distinguishes missing targets from cancellation.
Nested cast movements and spell instructions inherit replacement lineage.
Card-play helpers return typed outcomes and propagate nested spell and movement
records, so an enclosing `PreviousResult.Damage` includes actual nested damage
exactly once. A spell being cast successfully does not imply that every instruction
of that spell succeeded; prevented instructions do not retroactively fail the cast.
Durability-triggered sacrifice likewise propagates its nested operation records.
Preventing or replacing sacrifice does not undo successful durability loss.

Spell target selections have one slot per targeting effect in declaration order,
not per selected card. A skipped optional target is a `null` slot, including when
its eligible pool is empty. Optional targeting accepts zero or one card. Paid,
free and queued casts preserve these slots; queued casts snapshot the slot array.
Preselected targets bypass selection UI, not mandatory targeting or eligibility
checks. Invalid target slots fail before payment or spell execution.

Rules still call the existing presentation layer; separating presentation from
rules is deferred rather than part of this event architecture.

Queued triggered abilities receive an `EventContext` snapshot alongside
`TriggeredCardData`. Draw, heal and damage notifications include the original
source, event owner and cause; heal and damage also include requested and applied amounts.
Draw notifications include origin and destination zones. Other event paths do
not yet provide all of this information.

To add an effect:

1. Reuse an existing event type, or add an `EventRule` handler and register its type
   in `EventResolver`. The built-in mapping is explicit; `register_rule(type, script)`
   supports additional types on one resolver without replacing built-ins.
2. Use `Effect.new(event_type)` for a pass-through instruction, or extend `Effect`
   and implement `create_events()` when specific preparation is necessary.
3. Implement `validate_parameters()` and `get_description()` where appropriate.
4. Register the effect type with `EffectFactory` and add controller scenarios for
   event resolution, replacement and trigger timing.

`EventResolver.resolve()` applies registered replacements before calling the rule's
`apply()` implementation. Rules can reject an ineligible event in `can_begin()`
before replacements are considered, and must recheck mutable preconditions in
`apply()`. Effects must not resolve events in `create_events()`;
the parent effect owns the resolution boundary. Rule extensions must derive from
`EventRule`; registration rejects duplicates and unrelated scripts.

Controller zone changes, state-based deaths, and sacrifice costs resolve movement
events directly; channeling from hand and recycling from the graveyard use
separate replaceable events and do not emit movement events. Draws resolve draw instructions that
produce individual draw and movement events. Combat damage to creatures and
locations likewise resolves damage events directly rather than using the effect
stack. A controller-owned combat scope preserves state-based checks at the end of
combat instead of per-event deferral flags; events in
one strike and simultaneous deaths defer queued triggers until their batch ends.
Initiating a payment event pays that cost even when a replacement changes or
cancels the event.

Card creation, permanent removal and position swaps use
their own event types rather than movement events.
