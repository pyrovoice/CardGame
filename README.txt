Automated game tests:
- Install Godot 4.5 and Python 3. From the project root, run:
  python3 Test/run_tests.py --godot /path/to/godot
- The default is the controller suite. Use --suite view for view tests or
  --suite both for both suites. Use --test NAME to run an exact test name;
  with both suites it runs in each suite containing that name, and fails if
  neither contains it. For example:
  python3 Test/run_tests.py --suite view --test test_animation_completion
  Use --match '*shutdown*' to run a group of tests. Repeat --match to select
  multiple groups (their union); quote patterns to prevent shell expansion.
  Controller tests skip view updates but still load the game scene and assets.
  View tests use animations even though Godot runs with the headless display.
- Tests run in batches of eight per Godot process with isolated user data,
  a fresh game and test manager per scenario, and a 30-second process timeout.
  Pure coordinator tests skip game creation. Use --batch-size 1 for full
  process-per-test isolation, or --batch-size N to change the batch size.
  Up to four batches run concurrently; use --jobs 1 for serial execution or
  --jobs N to set concurrency. Set --timeout SECONDS to change the per-process
  timeout (including all tests in a batch); a crashed or timed-out batch fails
  all its tests. Use --verbose or --log-dir PATH for full logs.
  GODOT_BIN can supply the executable instead of --godot.
- The command exits nonzero for assertion failures, timeouts, missing results,
  or any Godot ERROR/SCRIPT ERROR, including startup and shutdown errors.
  A reported PASS only means that test's assertions passed; check the final
  summary for engine errors. Logs in --log-dir are overwritten on later runs.
  First-time checkouts may need a Godot import:
  /path/to/godot --headless --path . --import
  Inspect its output for errors; Godot may report errors while exiting with 0.

Player interaction:
- Compact 3D cards show the full artwork without embedded cost/power.
  Face-up hand cards have a small circular top-left cost badge; hovering lifts the
  whole expanded card above the hand, with Might at the artwork's bottom-right.
  Creatures in either side's Camp/frontline show Might / remaining life
  (Might minus marked damage) at the card's bottom-right instead.
  Face-down cards hide badges. Standalone 2D album/picker/popup views retain
  their normal embedded cost and power.
- Tokens default to their creator's battlefield, in the token owner's Camp.
  Death triggers retain the creator's last battlefield; spells use their cast
  battlefield. Explicit token destinations override this default.
- MatchRuntime is the scene-independent gameplay owner: it owns GameData,
  gameplay signals, rule coordinators, payment/ability services, per-match
  replacement registry and the shared InteractionCoordinator.
  Game exposes compatibility properties backed by that same state/lifetime;
  its event properties reference the actual runtime Signals, preserving
  subscription order rather than relaying duplicate events.
  MatchPresentation is the explicit port for prompts, card presentation,
  combat animation and resolved-event presentation. GameScenePresentation
  alone translates these operations and model references into scene UI.
  Prompt results return only after session cleanup, including on scene exit.
  SelectionRequest is an explicit payload, never a global current request.
  Selection results retain the legacy null-for-no-selection contract; callers
  retain a ResolutionContext/cancellation scope to distinguish shutdown from
  ordinary decline. Shutdown cancels that scope; decline does not.
  Runtime tests inject a presentation implementation without loading Game.
  Runtime tests also cast/pay, select additional costs, resolve spells,
  triggers/replacements, simultaneous combat/death, turns/AI and shutdown
  without constructing Game or card views. Separate matches do not share
  payment context or replacement registries.
  GameData now creates the three scene-free CombatLocationData instances.
  CombatZone binds/unbinds capture bars and completion controls to that state;
  models no longer construct or retain their location views. Indexed location
  queries work without a scene. Scene callers use CombatZone.location_data;
  GameData does not accept or retain location views.
  GameView owns weak card-model-to-view mappings, including temporary views;
  CardData never stores or returns Card nodes. Independent visualizer/popup
  nodes do not replace the match's registered card views.
  Effects, rules, keywords and replacements accept MatchRuntime. MatchContext
  normalizes legacy Game arguments at public compatibility entry points.
  Damage to a location uses LocationIndex (zero-based), not a CombatZone node;
  resulting damage records expose location_index. Floating-text descriptors
  carry CardData; only the scene adapter resolves their spatial positions.
- Game is the public facade and translates UI targets into commands.
  PlayerCommandQueue owns admission/revalidation, FIFO scheduling, pending
  state, execution permits, readiness subscriptions, cancellation and results.
  Game.pending_player_commands exposes a snapshot, not the queue container.
  MatchRuntime.player_actions owns model legality, gameplay readiness and
  execution for play, advance, retreat, channel, activation, combat and end turn.
  PlayerCommandQueue delegates these rules and execution directly to the runtime;
  it only adds client-specific scheduling, duplicate detection, visible-hand
  admission and presentation readiness. Scene-free clients use the same action
  rules and provide their own command scheduling; effects do not enter this queue.
  Advancing/retreating pays its tap and updates attack tracking in the runtime.
- PromptCoordinator owns scene-specific choice/selection presentation setup and
  cancellation routing. Its compatibility methods enter MatchRuntime sessions.
  SelectionManager owns scene selection controls; MatchSelections owns pure
  casting/target-slot results (legacy SelectionManager aliases remain).
  GameView owns presentation and session-scoped buttons.
  InteractionCoordinator remains the shared session lifetime/cancellation owner.
- TurnCoordinator owns turn/phase ordering and its control lock. CombatController
  is the single combat entry point, owning location start/resolution sequencing,
  control locks, completion bookkeeping and position exchanges. Its internal
  CombatResolver handles columns/overlap, strikes, Defender exchanges,
  Corrupted combat hooks, camp resting and survivor return. Damage still uses
  EventResolver, and Game preserves its combat and front-targeting entry points.
  Raw encounter resolution remains distinct from location completion/events.
  Starting combat locks frontline columns on both sides: deaths and retreats
  leave targeting/layout gaps until resolution. Any player-controlled movement
  into a locked frontline asks for a fitting gap or the rightmost open span,
  shown as clickable yellow rectangles. Automated clients/opponents choose the
  rightmost legal span. Movement events may restrict these choices with
  AllowedCombatColumns (an array of column starts; empty forbids placement).
  Chosen slots are revalidated before mutation. Explicit swaps still work.
  Before unresolved combat starts, AI Camp views preview their upcoming
  frontline positions without moving their models out of Camp. GameView
  reconciles a derived formation snapshot at idle frames, including membership,
  order, combat state and Giant widths; no card effect must notify the preview.
  Gameplay animations/prompts retain ownership, started fights keep their fixed
  slots, and resolved locations display their normal Camp layout.
  Focus/overview resizing updates projected positions in the same tween step
  as the battlefield grids, without a separate trailing unit-layout animation.
- CardCastCoordinator owns cast preparation, Replace/additional-cost/target
  selections, validation and payment sequencing. It uses MatchRuntime for
  prompts and MatchPayment for cost rules; MatchRuntime owns shared spell and
  permanent resolution. Payment always uses runtime.payment; there is no
  globally selected payment match. AbilityManager remains a legacy autoload
  facade with explicit match arguments.
- ResolutionCoordinator owns effect nesting, event/state-check deferral, the
  trigger stack, deferred countdown sacrifices and resolution sequencing.
  ResolvableQueue remains newest-first; EventResolver owns event/replacement
  rules. MatchRuntime owns concrete state-based gameplay rules; Game preserves
  its resolution facade and shared Signal handles.
- CardMovementCoordinator owns movement event construction, zone-transition
  lifecycle and leave-play ability cleanup. GameData owns zone mutation,
  EventResolver owns replacement processing and MatchPresentation owns animation.
  Game preserves its movement and ability-cleanup entry points.
  Combat entry and survivor returns use explicit presentation movement batches:
  independent cards animate concurrently, then combat waits for the whole batch.
  Gameplay moves/triggers remain ordered; prompts and moves leaving play wait
  for pending movement, and repeated moves of one card remain sequential.
- DeckCoordinator owns initial population, replenishment, consumables, deck
  lookup and end-turn refill bookkeeping. Lieutenant refills update their
  counters. Refills do not add consumables.
  Cards use MatchRuntime's shared creation path for model/presentation/ability
  setup. OpponentAI reads Lieutenant hands from GameData, never scene children.
- Currently danger is shared across locations, starts at 0, and increases when
  the player conquers a location. Lieutenant budgets use their current
  conquest-based formula; the Commander has a separate danger-based budget.
  The planned replacement is described under "Planned opponent design" below.
- MatchRuntime owns MatchOutcomeRules: indexed capture progress/rewards,
  thresholds, Lieutenant conquest bookkeeping and terminal-state detection
  run without a scene. A pre-reward capture notification lets the scene retain
  its presentation order. BattleOutcomeCoordinator adapts legacy view-based
  calls, capture presentation and one-time adventure result reporting; its
  runtime presentation subscription is disconnected on scene exit.
  Game retains scene switching; state checks still test defeat/victory before
  processing captures, with opponent capture priority when both sides qualify.
- CardFilter is the stateless trigger/payment filter matcher, operating on an
  explicit pool and optional source. Game's existing facade still defaults an
  empty pool to cards in play. GameUtility's structured criteria dialect is
  unchanged; the two filtering contracts are not implicitly interchangeable.
- OrphanedAbilityRegistry owns delayed/persistent ability registration,
  disconnection and end-turn expiry. Cleanup still follows the cleanup signal,
  so already queued abilities resolve even after unregistration. Game preserves
  its ability facade. Runtime shutdown disconnects card/orphaned subscriptions
  and clears only that match's replacements, including when leaving the scene.
- Idle controlled cards can be hovered and dragged while other cards animate.
  Mandatory selections and animations owning the same card retain priority.
- Dropped cards show a Queued marker until rules, interactions, combat and
  blocking gameplay animations settle. Commands execute FIFO, one per card.
  Queuing does not reserve gold or pay costs. Legality is checked on execution;
  invalid commands show a reason and restore the current layout.
- Admission-rejected drops return smoothly without overriding another pending
  preview or newer gameplay animation. Switching the displayed hand does not
  cancel accepted plays/channels; hidden hands cannot initiate new drops.
- Moving a queued card or changing its controller invalidates that command.
  Ending the game cancels the queue. Hover/layout/cosmetic animations do not
  themselves block command execution. Effect-generated actions are not queued
  as player commands.
- Ability clicks, combat start/resolution and end-turn use the same validated
  command gateway as drops. Ability identity and combat phase are rechecked
  before execution; repeated pending actions are rejected.
- Only the dispatcher can issue an active execution permit. Shared rules/effect
  operations stay independent; UI handlers must submit intents instead.
  Selection responses, inspection and hover are not gameplay commands.
- Selection requests distinguish effect source from casting presentation.
  Ability/effect prompts leave their source in place; only explicit casting
  selections request the casting display.
- Draft pickers and selections own their controls through interaction sessions.
  Prompts hide and release their exact button ownership before returning a
  result; stale cleanup cannot pop another prompt's controls. Shutdown hides
  active prompts and cancels resolution rather than running decline fallbacks.
- Turn and combat sequences stop cooperatively after awaited work on shutdown.
  Already applied work is not rolled back; locks and batch depths still unwind.
  Combat presentation collection is released even when cancellation occurs in
  a strike prompt. Runtime cleanup is idempotent and also runs when interactions
  were stopped separately before runtime shutdown.
- All floating text (damage, healing, capture and other feedback) is cosmetic:
  it never delays rules, prompts, combat completion or the next player command.
  Card movement and strike animations retain their gameplay ordering.
- "If I fought" checks whether the creature occupied either frontline when
  that location's combat resolution began. It does not require an opponent,
  a strike dealing damage, or remaining in the frontline after combat.

Design philosophy and goals:
In-Game:
- Losing a bonus to might also removes that much marked damage, down to zero.
  This uses the actual health lost when the modifier is removed, including
  stacked/overridden bonuses. It is a model adjustment, not healing or an event;
  applying a might penalty does not remove damage.
- Players build boards over multiple turns. Each archetype uses this differently, creating varied and interesting effects that develop over time.
- Archetypes should be unique but not completely parasitic. Most archetypes should work with some cards outside their theme. Limitations should be general characteristics rather than archetype-specific (e.g., "If this card has X trait" instead of "If this card is Archetype A").
- Game length should support various playstyles (aggro, midrange, combo, control). Aggro pressures opponents quickly, while control must still interact early to prevent opponents from gaining too much advantage.
- Combat is pivotal to any strategy, offering interesting and varied tactical options.
- Players must interact with the AI every turn through combat, resource management, or other mechanics.
- Comeback mechanics: Players should know when to retreat from a location to gain resources and when to commit resources to prevent opponents from gaining too much for too little. Opponents are expected to capture locations, but this shouldn't be too costly for players.
- Not every location should be captured each turn, but units should make progress every turn.
- Randomness and adaptability are key factors. Players need options, and gained resources should force adaptation.
- Players should be able to interact with opponent resources: reveal cards for combat preparation, reduce danger, temporarily remove specific cards from their pool...
- The opponent's archetype should give potential answers to the player and be closer to a puzzle to solve rather than a wall to break.

During a run
- Improve cards during the run with small buffs
- Add new cards to the deck and be able to deckbuild
- Have a sideboard that the player can use when they lose a game/accessible during the game with the extra deck

Between runs
- the player should feel progression between each run, either by unlocking new stuff or improving other stuff
- The player should have deckbuilding options and be able to customize their deck
- The player should have limited deckbuilding options and be forced to select one or two archetype starting a run

deckbuilding rules:
- Cards can have a rarity and a color. 
- Any color can be put into any deck, but a decklist will have a certain amount of copies for each color and rarity. For example, 3 blue common and 1 blue mythic and 1 red common. This can go up to 5
- Inbetween combats and certain events will allow the player to increase the maximum limit, and they can also adjust how many cards they want in their decklist inbetween runs.
- Ennemy cards do not have rarity or color and cannot be added to the player's decklist in any way.

Card idea:
	
- High power, but silence everything else you own at that location
- Stone giant: harmless, high defense, raise limit to conquer OR block additional creatures if it can survive

Archetypes:
- master of the wild Hunt: Boss monster followed by Wolves. Generates wolves, send them to attack creatures, stay alive while it has wolves
- Rabbits: generate tokens, boost all tokens
- Fishes: Effects to sacrifice your small fishes to summon random bigger fishes
- Faction with Negative effects on their monsters and a bunch of silence/Effect cancel
- Dwarf faction mining for gold and getting stronger the more gold they have
- Geomancer that vastly modify battlefields
- Circus act: alternate between balls, diabolo and something else. have a number of item set or flying, with cards setting or using flying items for effects depending on the type of Act, and cards to switch between acts. act difficulty?
- Pokemon: Capture opponent monsters and play them somehow
- Boss maker: Turn regular monster into Boss cards that go in the extra deck
- Spy archetype that can play cards in the opponent's zone (move oppoennt for easier attack, gets bonus when spying...)
- Make AHA! card: Target Boss monster do not deal damage this turn, if something I control is destroyed by opponent effect, return it to hand with -N cost...

Game rules:

- Gold: Gained each turn, starts at 3/turn, can grind up ?
Cards: Gained each turn, starts at 2/turn, can grind up? Can be traded for gold?
- Charges: Get charges on common game event (everytime a non-token creature dies?)
- Archetype/elemental charges: Gained by common game event of the specific type
- Fight: Each location has 6 slots for creatures on 3 lanes. Creatures always fill lanes from left to right and fight in their own lane. Each lane has a front row and a back row, with creatures attacking the front row first if possible.
- Player needs to places creatures on filled row before they can player creatures on free rows. Any row unprotected will have the creature attack the location directly. Dealing enough damage at a location will either damage it or capture it. Damaging grant a small reward and lower the requirement to capture, capturing grants a point and/or a special resource?
- Scoring: Captures bring the player closer to victory; opponent captures cost the player life and grant resources. See the planned opponent design below for pressure and capture incentives.
- Boss Deck: Contains Boss creatures that serve either as Boss and have strict requirements, or as Sideboard cards and have less strict requirements but cost more resources
- Locations: Up to three, they have a capture threshold, an effect and a reward. lose to many and lose the game, win by capture enough/resisting waves for a number of turn
- Hero power: Each hero has several shared power + an archetype power
- Have a target Corruption/Purity that gets higher for the corresponding player whenever they win at a location? Auto-balance the game, makes locations adapt to stronger sides organically
- Deck management: Players have a deck list and the deck is filled with 2 copies of each cards. Then, any time the deck's halfpoint is reached, a copy of all card is added. Possibility to play with probabilities by adding and removing cards to the decks, and also give a gold to the opponent when shuffling to open mill strategies?
- Hidden plays. Some cards played by the opponent are played hidden, and an effect in the game is the ability to reveal card played or cards in hand to prepare better for the fight with the opponent.
Charges: Get charges on common game event (everytime a non-token creature dies?)
Archetype/elemental charges: Gained by common game event of the specific type
Fight: Each location has 6 slots for creatures on 3 lanes. Creatures always fill lanes from left to right and fight in their own lane. Each lane has a front row and a back row, with creatures attacking the front row first if possible.
Player needs to places creatures on filled row before they can player creatures on free rows. Any row unprotected will have the creature attack the location directly. Dealing enough damage at a location will either damage it or capture it. Damaging grant a small reward and lower the requirement to capture, capturing grants a point and/or a special resource?
Boss Deck: Contains Boss creatures that serve either as Boss and have strict requirements, or as Sideboard cards and have less strict requirements but cost more resources
Locations: Up to three, they have a capture threshold, an effect and a reward. lose to many and lose the game, win by capture enough/resisting waves for a number of turn
Hero power: Each hero has several shared power + an archetype power
Have a target Corruption/Purity that gets higher for the corresponding player whenever they win at a location? Auto-balance the game, makes locations adapt to stronger sides organically
Deck management: Players have a deck list and the deck is filled with 2 copies of each cards. Then, any time the deck's halfpoint is reached, a copy of all card is added. Possibility to play with probabilities by adding and removing cards to the decks, and also give a gold to the opponent when shuffling to open mill strategies?

Combat:
	- Creatures are set left to right and front to back. All creatures accumulate their might, and damage is assigned to creatures in order to kill them.
	- Any spillover might is dealt to the location as purification or corruption. 
	- Each player has a Conquest target value. When they accumulate enough at a location, that location becomes captured with the benefits that implies
	- Capturing should bring the player closer to victory while creating meaningful trade-offs between locations.
	- Capturing in early game should be hard and take several turns, while becoming faster and easier with combat
	- Each capture increases the needed score to capture a location by that much
Ideas to justify pull and push: 
- Locations have a crystal that can be corrupted or fred, the player adds "good" resource while the opponent add "corruption" to it. Possible ressource: Vitality, to restore the crystal. Purification. 
- Add stuff to the opponent's deck or hand ("Fool, 2c 1p with no effect", here to waste opponent's ressource)
Questions:
- How much can a player prepare before starting scoring? What are ways to prevent the player from just farming resources before winning in one swoop?

Planned opponent design (not implemented):
- Goal: make neither rushing nor indefinite resource accumulation the ideal
  strategy. Players should balance capturing one location, choosing to lose
  another, and pursuing meaningful objectives beyond damage and resources.
- Danger is tracked separately for each location and increases there every
  turn. Preserve the current starting danger of 0 as the default; individual
  locations may have a higher base. Each location's opponent budget uses its
  own danger. The precise timing and interaction with capture remain to be
  defined; do not assume the current shared-danger behavior is already gone.
- A General Deck is a set of cards always available to the opponent General.
  Turn count or other conditions can unlock responses, paid by draining
  resources from locations when their conditions are met. Which locations
  contribute, payment order, and response timing still need rules.
- First General response: Wrath of Above. It can be played only if a location's
  danger is at least 5 and the player has at least four creatures there. At
  the beginning of the next turn, destroy all creatures at that location.
  Its cost, target selection and exact beginning-of-turn ordering are open.
- Make capturing a location desirable through opponent pressures or objectives.
  Ideas include forcing an opponent permanent to be sacrificed, removing a
  resource-generating location, an unblockable and unkillable opponent creature
  dealing damage each turn, or threats attacking resources at other locations
  or cards in the player's hand. These are candidates, not all mandatory
  simultaneous effects; their rules and balance remain to be designed.
- Necromancer sub-objective: a Graveyard permanent is replayed at the beginning
  of the turn and owns an internal container for stolen or created cards.
  Its ability replaces cards destined for the Necromancer's graveyard when
  they are created there or moved there from a player-owned location, sending
  them to that container instead. This includes cards stolen by Grave
  Whisperer's existing strike ability; it is the Graveyard's replacement
  ability, not a change to that creature's printed ability. Destroying the
  Graveyard for any reason loses its container; a new Graveyard starts empty.
  Effects that care about the Necromancer's discard treat its natural discard
  and the Graveyard's container together as one. Ordering, ownership,
  visibility, absence of the permanent, and interactions with other replacement
  effects still need explicit rules before implementation.

Other stuff:
- Find a way to have a Sphere mask transition: https://www.reddit.com/r/unrealengine/comments/lrd086/landscape_transition_effect_using_sphere_masks/ or https://www.reddit.com/r/godot/comments/1nidl3l/worldmerging_shader/ or https://github.com/lukky-nl/Stencil-Buffer-Holographic-Display
- Card shattering? https://www.reddit.com/r/godot/comments/1oywws4/godot_has_shatter_option/
- Make each location resolved on player choice, with possibility to play in-between each fight? Offers more startegy to the player, less confusion, gameplay possibility of repeating a battle...
- Make battlefield resolve separately
Find a way to have a Sphere mask transition: https://www.reddit.com/r/unrealengine/comments/lrd086/landscape_transition_effect_using_sphere_masks/ or https://www.reddit.com/r/godot/comments/1nidl3l/worldmerging_shader/ or https://github.com/lukky-nl/Stencil-Buffer-Holographic-Display
Make each location resolved on player choice, with possibility to play in-between each fight? Offers more startegy to the player, less confusion, gameplay possibility of repeating a battle...
- Difficulty levels like StS: Opponent gets extra resource, danger level grows faster, specific events on specific turns...
- How to manage flying units? Evasive


Github:
gh auth switch --user MaximeGEgym
gh auth switch --user pyrovoice