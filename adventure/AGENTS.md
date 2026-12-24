# Adventure

This folder owns the systems that manage the player's **current run outside combat**. Keep it separate from combat execution and from progression that persists between runs.

## Scope

- Put between-combat player activities here, such as shops, deckbuilding, card upgrades or other modifications, and any supporting run flow or UI.
- Keep run-scoped state and behavior here when they belong to those activities.
- Keep combat rules and combat execution in `Game/`. Adventure systems may hand off to combat and consume its results, but should not duplicate combat logic.
- Keep persistent, between-run unlocks and profile data in `MetaProgression/playerData.gd`; persistence is handled by `MetaProgression/player_data_storage.gd`.
- `MetaProgression/meta_trees.gd` validates and purchases progression choices and captures run snapshots; the model holds data only. Tree definitions own node positions and parent links. Progression UI and Adventure accept an injected player model (and UI storage) for isolated use without writing the live profile.
- Treat the “During a run” section of `README.txt` as current design context for run deckbuilding and card improvements; update it when those design goals change.

## Run travel and boss pacing

- Exploration Points (EP) are a run resource used for choices outside combat. EP and the Boss meter are separate values; gaining EP increases the meter by the same amount.
- Award EP after fights: 1 for a normal fight, 3 for an elite fight, and 5 for a boss fight. The meter can exceed 10.
- At a Boss meter value of 10 or more, the next opponent must be a boss. While waiting to face that boss, disable options that spend EP; non-EP actions such as deck modifications may remain available.
- On winning a boss fight, lower the current Boss meter by 10. The meter may become negative.
- A run has six bosses: three mid bosses and three ultimate bosses, alternating and starting with a mid boss. Winning the sixth boss ends the run in victory.
- Do not use a Slay the Spire-style fixed branching node map as the travel model. The player should have flexible choices of actions while traveling and between fights; retain the boss-meter requirement without forcing a single predetermined route.

## Implemented run flow

- `run_state.gd` owns the current in-memory run, three-card offer, EP, boss meter, Soulfire, fight type and result. `adventure_run.gd` holds that state across scenes. Starting a new run creates fresh state.
- Starting an Adventure snapshots the selected archetype, plus unlocked node IDs and player location base-life bonuses from the common and selected archetype trees. Each combat applies those bonuses to every player-side location's starting and reset life; opponent locations are unchanged. Later profile changes do not alter the run. Soulfire starts at 3, is not increased by progression, and carries between fights after combat losses.
- `adventure_ui.tscn` offers event cards; hold or use keyboard accept to enter a fight, and drag a non-fight card to the highlighted right quarter to destroy it. Replacing an event leaves the other slots unchanged and keeps at least one fight available. The Challenge boss button is available while exploring, including before the meter reaches 10; it does not consume an offer card.
- Run-start loads the selected deck and opens a normal first fight, without consuming an event offer. A victory opens Adventure for the player's next choice; defeat ends the run. Combat receives run Soulfire and location bonuses, resets shields, uses the Necromancer encounter as a placeholder, and reports win/loss once before returning to Adventure. Standalone combat has no progression bonus and continues to return to the main menu.
- A normal victory grants 1 EP; a boss victory grants 5 EP and then subtracts 10 from the boss meter. Six boss wins end the run; losses end it in defeat. Elite fights and service execution are not implemented yet.
- Combat commits its result once before navigation. If leaving combat fails, a blocking retry-only overlay retries navigation without recording the result or granting resources again. Adventure's existing completed-run menu exit preserves the run on navigation failure and clears it only when the menu transition is accepted; active runs cannot use that exit. Failed combat entry rolls back to exploration so the fight can be tried again.
- Services are shown as unavailable; they cannot charge EP. Healing is intended to offer restored Soulfire or an exploration-point reward, but its pricing and details are not implemented.

## Exploration choices

- Exploration mimics the in-game card destruction system: the player is offered three event cards at a time.
- Event card types: fight encounter, shop, card removal service, card improvement service, healing service.
- Dragging an event card to the right side of the screen destroys it and grants 1 EP (which also raises the Boss meter by 1).
- Long-pressing an event card enters that event.
- Fight encounter cards cannot be destroyed; they can only be entered.
- Each non-fight event offers several services the player can select (e.g. buy a card, remove a card, improve a card, heal).
- Services cost EP. Default cost is 1 EP per service; some services have a different base cost, and some increase in cost (e.g. each repeated use costs more). Keep costs data-driven per service rather than hardcoded.
- Services cannot be bought without enough EP, and are disabled while a boss fight is pending (see Boss meter rules above).

## Event and EP-spending ideas (brainstorm, not committed design)

Ideas to draw from when designing new events or services. Promote an idea into the rules above once it is agreed.

A **location** is one mid boss + ultimate boss pair (a run has three locations).

### Quests

Quests are lingering effects. They listen to run/game events (same event-driven approach as combat triggers) to track what the player does, and either grant a reward when their condition is met or spawn a follow-up event card for the player to discover later.

- **Investment**: pay EP now; a later event card returns the EP with a bonus.
- Destroy N opponents.
- Win a fight without losing any Soulfire or armor.
- Do not enter a shop for a whole location.

### Events

- **Random events**: narrative choices with trade-offs (gain a card but take damage, pay EP for an unknown reward, risky gambles).
- **Curses and pacts**: accept a downside card or rule in exchange for a strong benefit.
- **Run modifiers**: choose a rule that applies for the rest of the run (e.g. more elites for better rewards).
- **Allies**: recruit a character that brings a small card package or a once-per-fight ability (may build on `LieutenantData`).
- **Rivals**: a recurring opponent that can be fought early for a reward and grows stronger each time it is skipped.
- **Archetype discovery**: find and recruit an additional archetype during the run, giving access to its card pool in later shops/rewards.

### Services and rewards

- **One-time consumables**: items carried into a fight and used once (draw, extra mana, reveal opponent cards, remove an opponent card from their pool).
- **Deck powers**: persistent run-wide passive bonuses (relic-like) that modify the deck or combat rules.
- **Card objects**: attachments put on a specific card (equipment, sigils, enchantments) that stay with it for the run.
- **Copy a card** in the deck.
- **Transform a card**: replace it with one the player chooses among 3-5 proposed cards.
- **Draw more**: increase the player's card draw in combat.
- **Raise color limits**: increase the per-color/rarity copy limits of the decklist (`PlayerDeckBuildingData.increase_limit`).
- **Changing the event offer**: redraw the three event cards, look at upcoming ones, or keep one for later.
- **Boss meter**: rare, costly ways to lower the meter or delay the boss.
- **Weakening opponents**: remove a card from the next opponent's deck, or weaken a boss ahead of time.

### Scouting (player characteristic)

- Scouting is a player characteristic used in fights to reveal hidden information (e.g. opponent cards). Its combat behavior is implemented in `Game/`.
- Scouting points can be gained from Adventure events/services and from some cards.

## Working in this folder

- Follow the project’s Godot 4 GDScript conventions in `.github/instructions/gdscript.instructions.md` for GDScript files.
- Prefer clear ownership and explicit handoffs between run management and combat; avoid reaching into combat internals to implement between-combat behavior.
- As Adventure is implemented, update this file when its responsibilities, structure, or boundaries change. Keep it aligned with the actual code and decisions rather than leaving outdated plans.
