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

## Effect Execution Boundary
- Concrete effects receive `EffectExecutionContext`, not raw source `CardData` or `MatchRuntime`.
- Read permitted live or last-known source characteristics through `context.source_view()`; do not cache them across instructions.
- Build events through `context.event()` or `context.source_event()` so source identity and internal metadata remain attached centrally.
- Keep selected live targets and explicit affected locations separate from source characteristics. Do not recover source identity from internal metadata.
- The controller test `test_lki_effect_implementations_require_execution_context` guards this boundary.
- Use `event.patch(changes)` to modify the current operation, or `event.replaced_with(type, arguments)` followed by `resolve_instruction(game)` to substitute a fresh instruction through the complete effect lifecycle.
- Derive fallback and continuation parameters through `ResolutionContext.derive_instruction`; declare shared execution metadata in its single binding schema rather than maintaining caller-specific inheritance lists. Supply operation targets, destinations and continuations explicitly.
- Keep the bound instruction source distinct from an event's damage-attribution source. Use `event.child_event(type, arguments)` when a rule decomposes an operation and needs to preserve both.

## Queued Effect Presentation
- Queue ordinary effects through `ResolvableQueue`; its notifications make queuing independently presentable without awaiting or changing gameplay order.
- Match pending and resolving visuals through `QueuedResolvable.presentation_identity`, never the source card. Only intentionally grouped instructions share a presentation ticket.
- Use the `MatchPresentation` queued-trigger lifecycle. Discard, cancellation, clear and shutdown must release pending visuals and animation waiters; immediate bookkeeping stays invisible.
