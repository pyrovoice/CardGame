---
name: opponent-design
description: "Use when designing, implementing, reviewing, or testing opponent AI, per-location danger and budgets, General Deck responses, location capture incentives, or the Necromancer Graveyard sub-objective."
---

# Opponent design

Inspect the current checkout and card definitions before making changes.
Implement only the scope requested; do not silently change existing card rules
or invent unresolved gameplay decisions.

## Goal

Neither rushing the opponent nor accumulating resources indefinitely should
be the ideal strategy. Players should balance capturing one location, choosing
to lose another, and pursuing meaningful objectives beyond damage or resources.
Preserve compatible existing opponent logic where possible.

## Location danger and budgets

- Each location starts with base and accumulated danger of 0. Its Lieutenant's
  turn budget is 2 plus their sum; then accumulated danger increases by 1,
  including after the first budget calculation.
- After each combat, resolve combat deaths, the win draw, and associated effects
  before checking all locations at zero life for capture. Complete all capture
  cleanup and rewards in a wave before resolving resulting triggers; repeat for
  locations reduced to zero by those triggers.
- Sacrifices during capture do not award gold. An opponent capture still awards
  the player its separate 1-gold reward.
- Either side capturing a location resets its accumulated danger. A player
  capture increases its base danger by 1; an opponent capture decreases it
  by 1, to a minimum of 0. For a tie, apply both effects in that order.

## General Deck and responses

- After budgets are allocated and danger increases, the General plays copies
  of eligible General Deck cards before or after Lieutenant plays, as specified
  by each card (default before). Each card can be played at most once per turn,
  with at most two non-Free General plays total across both windows. Free cards
  are exempt from the total, not their printed cost.
- General cards pay their printed costs: take one from each location where possible,
  then cover shortages from the largest remaining budget, breaking ties in
  location order. A card cannot be played without sufficient resources.
- An opponent gold effect or cost without a Lieutenant role logs a warning and
  uses the leftmost Lieutenant's budget rather than a separate General pool.
- **Wrath of Above** targets the first location from left to right with danger
  at least 5 and at least four player-controlled creatures. It creates a
  Lingering effect that destroys all creatures there at the end of the current
  turn. Capturing that location removes it first.
- **Necromancer's Hand** is a zero-cost Free spell played after the Lieutenants.
  It creates a lingering effect at the location with the highest total power of
  Necromancer-controlled creatures. If the Necromancer wins combat at that location,
  it steals up to three random cards from the player's graveyard
  before capture cleanup. It expires after combat or at end of turn. Lingering
  effects remain at their location through capture unless they explicitly say
  otherwise; they are visible but aren't permanents and cannot be affected or
  counted by other effects.
- The combat winner is determined by all damage dealt to each side of the
  location after that combat starts, including damage from effects.

## Capture incentives

Create pressures and objectives that make capturing locations worthwhile.
Candidate ideas include forcing an opponent permanent to be sacrificed,
removing a resource-generating location, an unblockable and unkillable opponent
creature dealing damage every turn, and attacks on player resources at other
locations or on the player's hand. These are design candidates, not a requirement
to implement all of them at once.

## Necromancer Graveyard sub-objective

- Graveyard queues a trigger when a card is created in its controller's
  discard, moves there from the other discard, or moves from its location's
  battlefield to either discard. The trigger exiles and tracks that card if
  the same Graveyard is still in play and the card has not left that discard.
- Tracked cards remain in physical exile. The Graveyard's controller's discard
  queries include them for same-controller effects at its location and General
  effects at any location. Ordinary discard viewers do not display them.
- When Graveyard leaves play, its tracked cards remain in exile and are no
  longer associated with it. Other moves use their real exile origin.

## Workflow

1. Establish which planned behavior the user has asked to implement or test.
2. Trace the existing rules, card DSL, event ordering, and lifecycle in the
   current checkout; distinguish existing behavior from planned changes.
3. Ask the user when an unspecified decision changes gameplay or architecture.
4. Implement only authorized scope, with focused tests for the agreed rules,
   including ordering, replacement, per-location isolation, and cleanup where
   relevant. Update the DSL reference only when supported syntax changes.
