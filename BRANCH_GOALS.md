# Branch goals

This branch defines the following goals before the work is split into sub-branches.

## Combat assignments

- Before combat starts, the player can reorder opposing creatures and drag
  their own creatures from camp or another combat position to specific combat
  positions. Hovering a valid destination shows a rectangular glow; a thin
  blue line identifies a direct attack. Once combat starts, manual movement and
  reordering are locked; effects can still move creatures.
- Dropping a creature onto occupied friendly positions sends the overlapping
  creatures back to camp; a Giant can replace two creatures. A formation can
  temporarily contain invalid assignments, but combat cannot start until it is
  valid. Attempting to start it displays an error above the combat button.
- Normal movement stays within the creature's current location; effects can
  move creatures between locations.
- Opposing Elusive creatures are arranged on the left. The player cannot move
  an Elusive creature to the right of a non-Elusive opponent.
- Elusive creatures can only be blocked by Elusive creatures. An Elusive player
  creature may block a non-Elusive opponent, but is not required to do so.
- A creature may occupy an unopposed position once all opposing creatures of
  its own Elusive/non-Elusive category are blocked. A non-Elusive creature must
  never overlap an opposing Elusive creature, including with a Giant's second
  column. Giants occupy two columns and can block one or two creatures.
- Opponent attacks and combat strikes otherwise remain unchanged. Trample
  retains its existing excess-damage behavior. Remove Defender for now.

## Win rewards and channeling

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

## Details to resolve

- What happens to win rewards after the third win?
- How are ties, or the absence of an archetype, handled for the archetype coin?
- What happens if the Draw coin's effect triggers with an empty deck?
