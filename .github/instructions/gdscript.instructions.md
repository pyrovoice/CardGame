---
description: "Guidelines and coding conventions for Godot 4 GDScript in this card game project. Covers static typing, node life cycle, and context folders."
applyTo: "**/*.gd"
---

# GDScript Architecture Guidelines

## Workspace & Context Context
- When working on game mechanics, always refer to the `Game` and `Shared` folders (`Game/scripts/`, `Game/scenes/`, `Shared/scripts/`).
- Engine configurations and project-wide autoloads reside in `project.godot`.

## GDScript & Godot 4 Conventions
- **Explicit Typing**: Use static typing everywhere possible (`var card: CardData`, `func execute(action: GameAction) -> void:`).
- **Naming Conventions**:
  - `class_name` in PascalCase (e.g. `CardLoader`, `BaseTestManager`).
  - Functions and variables in `snake_case` or project-consistent camelCase where established (e.g., maintain local file consistency).
  - Enums in PascalCase or SCREAMING_SNAKE_CASE as defined in core types (e.g. `EffectType.Type`).
- **Memory & Node Lifecycle**:
  - Distinguish between `RefCounted` objects (e.g. `EffectType`, `CardData`) and `Node` / `Node3D` / `Control` instances (`queue_free()` when removing nodes).
  - Avoid creating dangling signals; disconnect or ensure node cleanup on destruction.
- **Queue and State Operations**:
  - Game actions should route through the proper queue resolution mechanisms (`ResolvableQueue.gd`, `AbilityManager.gd`).
  - Do not modify state directly across layers if a manager or queue event handles it.
  - Zone reads return copies; route membership changes through `GameData` so detachment records card history. Use `shuffle_deck` to reorder a deck.

## Effect Execution Boundary
- Concrete effects receive `EffectExecutionContext`, not raw source `CardData` or `MatchRuntime`.
- Read permitted live or last-known source characteristics through `context.source_view()`; do not cache them across instructions.
- Build events through `context.event()` or `context.source_event()` so source identity and internal metadata remain attached centrally.
- Keep selected live targets and explicit affected locations separate from source characteristics. Do not recover source identity from internal metadata.
- The controller test `test_lki_effect_implementations_require_execution_context` guards this boundary.
- Use `event.patch(changes)` to modify the current operation, or `event.replaced_with(type, arguments)` followed by `resolve_instruction(game)` to substitute a fresh instruction through the complete effect lifecycle.
- `OperationResult.was_replaced` records replacement of that operation independently of the replacement chain's final status.
- Derive fallback and continuation parameters through `ResolutionContext.derive_instruction`; declare shared execution metadata in its single binding schema rather than maintaining caller-specific inheritance lists. Supply operation targets, destinations and continuations explicitly.
- Keep the bound instruction source distinct from an event's damage-attribution source. Use `event.child_event(type, arguments)` when a rule decomposes an operation and needs to preserve both.

## Action Preparation
- Casting and activated abilities normalize definitions into `ActionRequirements`; keep their lifecycles separate while sharing cost, target and validation components.
- Compile filter definitions once per action, but evaluate pools and resources against current game state. Reuse those requirements for final pre-payment validation.
- Compile resolution-choice filters once over the candidate pool and use `select_in_pool_order` to preserve its order. Ordinary `CardFilter.select` retains OR-branch order.
- Internal payment planners accept normalized `ActionCosts`, not parallel raw cost definitions. Keep `CardCastCoordinator.Mode` through commit/payment; adapt compatibility booleans only at public boundaries.
- Pass the existing `ActionCosts.Context` through numeric preparation and payment. Build one synchronous payment plan after choices; do not cache approval across prompts or recompute the same plan before committing it.
- Check budget and Recycle division limits before multiplying supplied X values, including compatibility entries that bypass numeric selection.
- Bind resolution choices into `SelectionRequest` and dispatch through `EffectExecutionContext`. Share request count and membership validation rather than forwarding individual selection fields.
- Choose X before dependent targets through `XCost`. Keep its value in the preparation context until payment preflight succeeds; automated choice policy belongs to `OpponentAI`.
- Keep resolution-only choices at resolution. Source and recipient targets use the same `TargetRequirement` path with explicit named bindings.
- Use `ActionTargets` and `MatchSelections.TargetBindings` for target groups on spells and queued abilities, including repeated instructions. Choose each group before resolution and revalidate it independently.

## Queued Effect Presentation
- Queue ordinary effects through `ResolvableQueue`; its notifications make queuing independently presentable without awaiting or changing gameplay order.
- Match pending and resolving visuals through `QueuedResolvable.presentation_identity`, never the source card. Only intentionally grouped instructions share a presentation ticket.
- Use the `MatchPresentation` queued-trigger lifecycle. Discard, cancellation, clear and shutdown must release pending visuals and animation waiters; immediate bookkeeping stays invisible.
