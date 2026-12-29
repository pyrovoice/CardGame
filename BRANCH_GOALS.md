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
  2. Second win: one random coin in hand.
  3. Third win: one channel refresh.
- Later wins give no progression reward.
- By default, the player can channel one card per turn: move it from hand to
  the channel to gain one gold, losing the card.
- A channel refresh grants one additional, single-use channel. Extra channels
  are cumulative, never expire, and are used after the normal turn's channel.
- Late Hero refreshes combat and separately grants a card on the next win at
  its location that turn; it does not refresh the progression rewards.

## Coins

- Coins are cards that cannot be played and can only be channeled.
- Channeling a coin triggers its effect through the existing effect system,
  granting its additional reward or lingering effect.
- Copper coins have no additional effect and do not count as the first
  non-copper coin channeled that turn.
- The first non-copper coin channeled each turn grants its bonus:
  - **Gold coin:** gain one extra gold.
  - **Archetype coin:** gain one gold that can only be spent to play cards of
    the archetype chosen at the beginning of the run. If no archetype was
    chosen, gain ordinary gold instead.
  - **Draw coin:** create a lingering effect for this turn. It checks
    immediately and whenever the hand changes; if the controller's hand is
    empty, draw a card and remove the effect. It can trigger only once.
- The random coin reward can produce any coin; a dedicated coin sublist can be
  used for selection. Restricted gold is spent before ordinary gold, and generic
  gold loss also consumes restricted gold first. Activated abilities cannot
  be paid with restricted gold.
- Draw coin's effect is consumed if it attempts to draw from an empty deck.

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
