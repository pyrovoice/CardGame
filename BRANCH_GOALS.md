# Branch goals

This file tracks completed and planned work across sub-branches.

## Combat assignments (completed)

- Creatures remain in their side's battlefield at a location; camp and combat
  are not separate game zones. Combatants are tracked separately during combat.
- Before combat starts, the player can reorder eligible opposing creatures and
  arrange their own creatures in a view-only formation draft. Hovering a valid
  destination shows a rectangular glow; a thin blue line identifies a direct
  attack. Draft changes do not change game data or trigger effects.
- Dropping a creature onto occupied friendly positions sends the overlapping
  creatures back to the draft bench; a Giant can replace two creatures. The
  backend validates combatant positions when combat is declared: an invalid
  formation remains editable, while stale or impossible data refreshes the
  draft. Bench order has no gameplay meaning.
- All eligible opposing creatures participate. Once combat starts, manual
  reordering is locked, but effects can add or remove combatants and move
  creatures between locations. Combatant status clears when combat ends.
- End turn is blocked while any fight is active or available. Each fight,
  including an empty or refreshed one, must be resolved explicitly.
- Opposing Elusive creatures are arranged on the left. The player can place
  their Elusive creatures anywhere, including in an unopposed position once
  all opposing Elusive creatures are blocked.
- Elusive creatures can only be blocked by Elusive creatures. An Elusive player
  creature may block a non-Elusive opponent, but is not required to do so.
  This restriction applies to declaration only; combatants facing each other
  afterward fight normally, including after an effect changes their positions.
- A creature may occupy an unopposed position once all opposing creatures of
  its own Elusive/non-Elusive category are blocked. A non-Elusive creature must
  not be declared overlapping an opposing Elusive creature, including with a
  Giant's second column. Giants occupy two columns and can block one or two creatures.
- Opponent attacks and combat strikes otherwise remain unchanged. Trample
  retains its existing excess-damage behavior. Remove Defender for now.

## Win rewards and channeling (next)

- Wins continue to be determined as before: by the highest damage dealt since
  combat started.
- Reward progression belongs to the whole game, rather than individual
  locations:
  1. First win: one card.
  2. Second win: one random coin.
  3. Third win: one channel refresh.
- By default, the player can channel one card per turn: move it from hand to
  the channel to gain one gold, losing the card.
- A channel refresh grants one additional, single-use channel. Extra channels
  are cumulative and allow further channeling after the normal turn's channel
  has been used.

## Coins

- Coins are cards that cannot be played and can only be channeled.
- Channeling a coin triggers its effect through the existing effect system,
  granting its additional reward or lingering effect.
- Copper coins have no additional effect and do not count as the first
  non-copper coin channeled that turn.
- The first non-copper coin channeled each turn grants its bonus:
  - **Gold coin:** gain one extra gold.
  - **Archetype coin:** gain one coin that can only be spent on the archetype
    most represented in the player's decklist.
  - **Draw coin:** create a lingering effect for this turn. It checks
    immediately and whenever the hand changes; if the controller's hand is
    empty, draw a card and remove the effect. It can trigger only once.
- The random coin reward can produce any coin; a dedicated coin sublist can be
  used for selection.

## Base life

- Raise both sides' starting life to 20.

## Global view

- Zoom out slightly while keeping the battlefields centered and prominent.
- Make room for general information near the top of the screen, including
  hands, graveyards, and graveyard card counts.
- Focus this branch on the movement and layout; further view changes can follow.

## Consistent interaction glow (new branch)

- Reuse the blue glow for interaction highlights everywhere, especially cards
  in hand and creature attack-position previews.
- Keep the glow style consistent while adapting its color to the interaction
  or feedback being communicated.

## Game-state snapshots and saving (future branch)

- Evaluate a reusable way to save and restore the game data model rather than
  relying on the current shallow `GameData.duplicate_state()` copy.
- A snapshot must remain independent of later changes to the live game while
  preserving shared card identity within the restored state. Cover card zones,
  costs and temporary modifiers, and other state needed to resume play.
- Test saving, changing the live game, and restoring the snapshot, including
  multiple references to the same card. Determine the supported save points and
  how runtime-only objects and signal connections are reconstructed.
- Investigate these tools before choosing an approach:
  - Godot's [Resource.duplicate_deep()](https://docs.godotengine.org/en/stable/classes/class_resource.html#class-resource-method-duplicate-deep)
    for in-memory snapshots and [ResourceSaver](https://docs.godotengine.org/en/stable/classes/class_resourcesaver.html)
    for disk saves. They require appropriately storage-marked Resource data.
  - [SaveKit](https://github.com/fernforestgames/godot-savekit), which supports
    in-memory and disk saves and deduplicates its supported custom resources.
  - [Godot Ref Serializer](https://github.com/KoBeWi/Godot-Ref-Serializer),
    which supports registered `RefCounted` data but not Resources or Nodes.
- None of these is a verified drop-in solution: `GameData` is `RefCounted`,
  `CardData` is a `Resource`, and much of their state is not storage-marked.

## Details to resolve

- What happens to win rewards after the third win?
- How are ties, or the absence of an archetype, handled for the archetype coin?
- What happens if the Draw coin's effect triggers with an empty deck?
