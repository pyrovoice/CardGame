extends RefCounted
class_name Effect

## Base class for all ability effects
## Effects construct event data; the shared resolver and rules perform state changes.

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
var _event_creation_failed: bool = false
var _event_creation_declined: bool = false
var event_owner: GameEventScript.Owner
var event_type: EffectType.Type

func _init(type: EffectType.Type = EffectType.Type.NONE) -> void:
	event_type = type

# ─── Parsed Parameters (Instance Variables) ──────────────────────────────────
# These are set by _parse_parameters() before create_events() runs.
# Child classes can directly use these instead of parsing parameters dict.

## Common zone parameters
var dest_zone: GameZone.e
var origin_zone: GameZone.e

## Quantity parameters
var num_cards: int
var amount: int
var num_damage: int

## Selection parameters
var choice_type: String
var valid_card: String
var affected: String
var defined: String
var targets: Array[CardData]

## Effect configuration
var condition: String
var duration: String
var mandatory: bool

## Token/card creation
var token_script: String
var pool: String
var archetype: String

## Targeting
var valid_targets: String
var target: String

## Modification
var power_bonus: int
var types: String
var keyword: String

## Nested effects
var sub_ability_effect_type: String
var sub_ability_parameters: Dictionary

## Card creation parameters
var include_legendary: bool
var modif: String

## Delayed effect parameters
var trigger_event
var nested_effect_type
var nested_parameters: Dictionary

## Specific targeting
var target_card: CardData
var triggered_card_data: CardData

## Position switching
var switch_with: String
var only_same_location: bool

## Alternative resolution
var alternative_resolve_effect_type: String
var alternative_resolve_parameters: Dictionary

## Construct events without applying them. The parent resolves them in order.
func create_events(parameters: Dictionary, context: EffectExecutionContext) -> Array[GameEventScript]:
	if event_type == EffectType.Type.NONE:
		_event_creation_failed = true
		push_error("Effect: specify an event type or implement create_events()")
		return []
	return [context.event(event_type, parameters)]

## Resolve the full effect lifecycle: parse, select, create events, resolve, remember, follow up.
func resolve(parameters: Dictionary, source_card_data: CardData, host: Object) -> OperationResult:
	var game_context: MatchRuntime = MatchContext.from_host(host)
	return await game_context.resolve_effect(self, parameters, source_card_data)

func _resolve(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> OperationResult:
	return await InstructionSequence.run(self, parameters, source_card_data, game_context)

## Validate that required parameters are present
## @param parameters: Dictionary - Effect parameters to validate
## @return: bool - True if parameters are valid
func validate_parameters(parameters: Dictionary) -> bool:
	# Base implementation - override in subclasses for specific validation
	return true

## Declare player-selections this effect needs resolved before create_events() is called.
## Override when the effect needs a player choice upfront.
## run() fulfils each SelectionRequest via game_context.select_cards(request) and
## injects the result into parameters[request.result_key] before calling execute().
## Default: no selections needed.
func declare_selections(parameters: Dictionary, context: EffectExecutionContext) -> Array:
	return []

## Get a human-readable description of this effect
## @param parameters: Dictionary - Effect parameters
## @return: String - Description of the effect
func get_description(parameters: Dictionary) -> String:
	return "Generic effect"

## Parse all parameters from the dictionary into instance variables.
## Called by resolve() before create_events(). Sets defaults for missing parameters.
## Child classes should NOT override this - all parsing is centralized here.
func _parse_parameters(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime,
		parse_numeric: bool = true) -> void:
	# Zone parameters
	event_owner = source_event_owner(parameters, source_card_data, game_context)
	parameters["eventOwner"] = event_owner
	if event_owner == GameEventScript.Owner.OPPONENT and not parameters.has("eventOwnerRole"):
		var source_view: SourceCardView = resolve_source_view(parameters, source_card_data, game_context)
		if source_view:
			parameters["eventOwnerRole"] = source_view.lieutenant_role
		else:
			parameters["eventOwnerRole"] = ""
			parameters["_SourceControllerMetadataUnavailable"] = true
	var player_perspective: bool = event_owner != GameEventScript.Owner.OPPONENT
	var recipient_is_player: bool = GameEventScript.recipient_owner(parameters, event_owner) != GameEventScript.Owner.OPPONENT
	var destination_str: String = parameters.get("Destination", "Battlefield")
	dest_zone = parse_destination(destination_str, recipient_is_player)
	
	var origin_str: String = parameters.get("Origin", "Graveyard.Player")
	origin_zone = parse_destination(origin_str, recipient_is_player)
	
	# Quantity parameters (handle various names)
	if parse_numeric:
		var count: Variant = parameters.get("NumCard", parameters.get("Num", parameters.get("tokens_to_create", 1)))
		if count is String and count == "FightsWonThisTurn":
			num_cards = game_context.data.fights_won_this_turn(player_perspective)
		else:
			num_cards = resolve_numeric(count, ResolutionContext.from_parameters(parameters))
		amount = resolve_numeric(parameters.get("Amount", parameters.get("NumCards", 1)), ResolutionContext.from_parameters(parameters))
		num_damage = resolve_numeric(parameters.get("NumDamage", 0), ResolutionContext.from_parameters(parameters))
	
	# Selection parameters
	choice_type = parameters.get("Choice", "Random")
	valid_card = parameters.get("ValidCard", parameters.get("ValidCards", "Card"))
	affected = parameters.get("Affected", "")
	defined = parameters.get("Defined", "You")
	targets.assign(parameters.get("Targets", []))
	
	# Effect configuration
	condition = parameters.get("Condition", "")
	duration = parameters.get("Duration", "Permanent")
	mandatory = parameters.get("Mandatory", true)
	
	# Token/card creation
	token_script = parameters.get("TokenScript", "")
	pool = parameters.get("Pool", "")
	archetype = parameters.get("Archetype", "")
	
	# Targeting
	valid_targets = parameters.get("ValidTargets", "Any")
	target = parameters.get("Target", "")
	
	# Modification
	if parse_numeric:
		power_bonus = resolve_numeric(parameters.get("PowerBonus", 0), ResolutionContext.from_parameters(parameters))
	types = parameters.get("Types", "")
	keyword = parameters.get("KW", "")
	
	# Nested effects
	sub_ability_effect_type = parameters.get("subAbility_effect_type", "")
	sub_ability_parameters = parameters.get("subAbility_parameters", {})
	
	# Card creation parameters
	include_legendary = parameters.get("IncludeLegendary", false)
	modif = parameters.get("Modif", "")
	
	# Delayed effect parameters
	trigger_event = parameters.get("TriggerEvent", null)
	nested_effect_type = parameters.get("NestedEffectType", null)
	nested_parameters = parameters.get("NestedParameters", {})
	
	# Specific targeting
	target_card = parameters.get("TargetCard", null)
	triggered_card_data = parameters.get("TriggeredCardData", null)
	
	# Position switching
	switch_with = parameters.get("SwitchWith", "")
	only_same_location = parameters.get("OnlySameLocation", true)
	
	# Alternative resolution
	alternative_resolve_effect_type = parameters.get("alternativeResolve_effect_type", "")
	alternative_resolve_parameters = parameters.get("alternativeResolve_parameters", {})

## Check if an effect requires selecting a target based on its parameters
## @param parameters: Dictionary - Effect parameters to check
## @return: bool - True if effect has ValidTargets parameter (requires targeting)
static func requires_target(parameters: Dictionary) -> bool:
	"""Check if effect parameters indicate targeting is required"""
	# Effect requires targeting if it has ValidTargets parameter
	return parameters.has("ValidTargets")

## Check whether this effect can validly resolve given the current game state.
## Return false to signal that the primary effect has no valid targets/conditions,
## which causes AbilityManager to run the alternativeResolve fallback (if one is set).
## Override in subclasses for effects that have optional targets or conditions.
## @return: bool - True (default) means "go ahead and execute"
func can_execute(parameters: Dictionary, context: EffectExecutionContext) -> bool:
	# Check mandatory Condition$ if specified (use parsed instance variable)
	if not condition.is_empty() and not context.condition_matches(condition):
		print("🚫 [CAN_EXECUTE] Condition failed: ", condition)
		return false

	if not targets.is_empty():
		return true

	# If the effect specified ValidTargets, require that targets were actually resolved
	if parameters.has("ValidTargets"):
		var targets_in_params = parameters.get("Targets", [])
		print("🔍 [CAN_EXECUTE] ValidTargets present, checking Targets: ", targets_in_params.size(), " targets")
		if targets_in_params.is_empty():
			print("🚫 [CAN_EXECUTE] No targets provided for effect with ValidTargets")
			return false

	return true

# ─── Sub-Ability + Remembered Cards ──────────────────────────────────────────

## Resolve Card.Remembered or Card.InFrontOfMe to their affected cards.
## Otherwise returns an empty array — caller should fall through to its own targeting.
static func resolve_affected(parameters: Dictionary, source_card_data: CardData,
		game_context: MatchRuntime) -> Array[CardData]:
	if parameters.get("Affected", "") == "Card.Remembered":
		return ResolutionContext.from_parameters(parameters).remembered_cards
	if parameters.get("Affected", "") == "Card.InFrontOfMe":
		var source_view: SourceCardView = resolve_source_view(parameters, source_card_data, game_context)
		if not source_view or not source_view.is_live:
			return []
		return game_context.get_creatures_in_front(source_card_data)
	return []

func prepare_continuation(parameters: Dictionary, previous_result: Dictionary) -> Dictionary:
	var sub_type_str: String = parameters.get("subAbility_effect_type", "")
	if sub_type_str.is_empty():
		return {}
	var sub_type = EffectType.string_to_type(sub_type_str)
	var sub_params: Dictionary = parameters.get("subAbility_parameters", {}).duplicate()
	var mode: String = parameters.get("subAbility_mode", "always")
	if mode == "always" and (self is DraftEffect or self is RecycleEffect):
		mode = "if_success"
	if mode in ["if_success", "when_success"] and not previous_result["success"]:
		return {}
	if mode == "if_failure" and previous_result["success"]:
		return {}
	sub_params["PreviousResult"] = previous_result
	return {"effect_type": sub_type, "parameters": sub_params, "queued": mode == "when_success"}

static func _resolve_previous_values(parameters: Dictionary) -> void:
	for key: String in ["Amount", "NumDamage", "NumCard", "Num", "NumCards", "PowerBonus", "ChoiceMin", "ChoiceMax"]:
		if not parameters.has(key) or not parameters[key] is String:
			continue
		var expression: String = parameters[key]
		if expression not in ["PreviousResult.Damage", "PreviousResult.LastAmount"]:
			continue
		if not parameters.has("PreviousResult"):
			push_error("Effect: " + expression + " requires a previous result")
			continue
		var records: Array = parameters["PreviousResult"].get("events", [])
		var value: int = 0
		if expression == "PreviousResult.Damage":
			for record: Dictionary in records:
				if record.get("event_type") == EffectType.Type.DEAL_DAMAGE:
					value += record.get("data", {}).get("amount", 0)
		elif not records.is_empty():
			value = records.back().get("data", {}).get("amount", 0)
		parameters[key] = value

## Resolve a parameter value that may be a literal int or a runtime formula string.
## Formulas are evaluated against the explicit resolution context at execution time.
##
## Supported formulas:
##   "Card.Remembered.Power"  → power of the first remembered card (0 if none)
##
## Example card text:  NumDmg$ Card.Remembered.Power
static func resolve_numeric(value, context: ResolutionContext = null) -> int:
	if value is int:
		return value
	if value is String:
		match value:
			"Card.Remembered.Power":
				if context and not context.remembered_cards.is_empty():
					return context.remembered_cards[0].power
				return 0
			"Card.Remembered.Toughness":
				if context and not context.remembered_cards.is_empty():
					return context.remembered_cards[0].toughness
				return 0
		# Fall back to plain integer parse
		if value.is_valid_int():
			return int(value)
		push_warning("Effect.resolve_numeric: unknown formula '" + str(value) + "', defaulting to 0")
		return 0
	return 0

## Resolve the two power formulas that intentionally have different source
## semantics. A queued ability source may use LKI after leaving its expected zones; a cast-time
## source target is an ordinary target and never falls back to LKI.
static func resolve_power_formula(value: String, source: CardData, game: MatchRuntime,
		parameters: Dictionary) -> Variant:
	if value == "Card.SourceTarget.Power":
		var source_target: CardData = parameters.get("PowerSourceTarget")
		if not source_target or not GameZone.is_in_play(
				game.game_data.get_card_zone(source_target)):
			return null
		return source_target.power
	if value == "Card.Source.Power":
		if parameters.has("BoundSourceCardData") and parameters["BoundSourceCardData"] != source:
			return null
		var source_view: SourceCardView = resolve_source_view(parameters, source, game)
		return source_view.power if source_view else null
	return null

## Resolve only the effect's registered source. The zone policy is required
## metadata; callers cannot silently fall back to a broader default.
static func resolve_source_view(parameters: Dictionary, source: CardData,
		game: MatchRuntime) -> SourceCardView:
	if parameters.has("BoundSourceCardData") and parameters["BoundSourceCardData"] != source:
		return null
	var zone_value: Variant = parameters.get(CardAbility.SOURCE_ZONES)
	if not zone_value is Array:
		return null
	var zones: Array = []
	zones.assign(zone_value)
	return SourceCardView.resolve(source, game, zones)

static func default_source_zones() -> Array:
	return GameZone.parse_trigger_zones("Battlefield")

static func source_event_owner(parameters: Dictionary, source: CardData,
		game: MatchRuntime) -> GameEventScript.Owner:
	if parameters.has("eventOwner"):
		return GameEventScript.infer_owner(parameters, null)
	var source_view: SourceCardView = resolve_source_view(parameters, source, game)
	if not source_view:
		return GameEventScript.Owner.UNASSIGNED
	return GameEventScript.Owner.PLAYER if source_view.player_controlled else GameEventScript.Owner.OPPONENT

## Parse a Destination$ parameter into a specific GameZone enum value.
## Takes into account the controller of the source card to determine player vs opponent zones.
##
## Supported destinations:
##   "Battlefield" → LOCATION_1_PLAYER_CAMP (player) or LOCATION_1_OPPONENT_CAMP (opponent)
##   "Battlefield.Player" → LOCATION_1_PLAYER_CAMP (explicit)
##   "Battlefield.Opponent" → LOCATION_1_OPPONENT_CAMP (explicit)
##   "Graveyard" → GRAVEYARD_PLAYER or GRAVEYARD_OPPONENT
##   "Hand" → HAND_PLAYER or HAND_COMMANDER (opponent hand cards belong to a specific Lieutenant; this role-agnostic helper falls back to the Commander's hand)
##   "Deck" → DECK_PLAYER or DECK_OPPONENT
##   "ExtraDeck" → EXTRA_DECK_PLAYER (opponent extra deck not typically used)
##
## @param destination_str: String - The destination zone name (e.g., "Graveyard" or "Graveyard.Player")
## @param is_player_controlled: bool - Whether the source card is player controlled (used when no explicit suffix)
## @return: GameZone.e - The specific zone enum value
static func parse_destination(destination_str: String, is_player_controlled: bool) -> GameZone.e:
	# Handle explicit .Player / .Opponent / .Controller suffix
	var explicit_player: bool = is_player_controlled
	var zone_name: String = destination_str
	
	if destination_str.ends_with(".Player"):
		explicit_player = true  # Absolute: always player zones
		zone_name = destination_str.substr(0, destination_str.length() - 7)  # Remove ".Player"
	elif destination_str.ends_with(".Opponent"):
		explicit_player = not is_player_controlled  # Relative: opponent of controller
		zone_name = destination_str.substr(0, destination_str.length() - 9)  # Remove ".Opponent"
	elif destination_str.ends_with(".Controller"):
		explicit_player = is_player_controlled  # Relative: same as controller
		zone_name = destination_str.substr(0, destination_str.length() - 11)  # Remove ".Controller"
	
	match zone_name:
		"Battlefield":
			return GameZone.e.LOCATION_1_PLAYER_CAMP if explicit_player else GameZone.e.LOCATION_1_OPPONENT_CAMP
		"Graveyard":
			return GameZone.e.GRAVEYARD_PLAYER if explicit_player else GameZone.e.GRAVEYARD_OPPONENT
		"Hand":
			return GameZone.e.HAND_PLAYER if explicit_player else GameZone.e.HAND_COMMANDER
		"Deck":
			return GameZone.e.DECK_PLAYER if explicit_player else GameZone.e.DECK_OPPONENT
		"ExtraDeck":
			return GameZone.e.EXTRA_DECK_PLAYER if explicit_player else GameZone.e.EXTRA_DECK_PLAYER
		"Exile":
			return GameZone.e.EXILE_PLAYER if explicit_player else GameZone.e.EXILE_OPPONENT
		_:
			push_warning("Effect.parse_destination: unknown destination '" + destination_str + "', defaulting to Battlefield")
			return GameZone.e.LOCATION_1_PLAYER_CAMP if explicit_player else GameZone.e.LOCATION_1_OPPONENT_CAMP

## Return all in-play cards matching ValidCard$, selected per Choice$/NumCard$.
## Choice$ Random (default) picks without UI; Choice$ Player triggers selection UI.
func get_affected_cards(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime, optional_selection: bool = false) -> Array[CardData]:
	var all_in_play: Array[CardData] = game_context.game_data.get_cards_in_play()
	return await filter_and_select_cards(all_in_play, parameters, "play", "Select Target", source_card_data, game_context, optional_selection)

## Sync check: true if any in-play card matches the ValidCard$ filter.
## Use this in can_execute overrides to avoid the async cost of get_affected_cards.
func _has_valid_affected_cards(parameters: Dictionary, game_context: MatchRuntime) -> bool:
	var valid_card: String = parameters.get("ValidCard", "")
	if valid_card.is_empty():
		return true
	var criteria = GameUtility.parseCriteria(valid_card)
	for card in game_context.game_data.get_cards_in_play():
		if GameUtility.matchesCardDataCriteria(card, criteria):
			return true
	return false

## Select cards from a filtered list based on choice type
## @param filtered_cards: Array[CardData] - Cards available for selection
## @param num_to_select: int - Number of cards to select
## @param choice_type: String - Selection method: "Random", "Player", or default (first N)
## @param valid_card_type: String - Type description for UI (e.g., "Creature")
## @param selection_context: String - Context for UI (e.g., "Move Card")
## @param source_card_data: CardData - The card that is the source of this effect
## @param game_context: MatchRuntime - The game context for accessing game state
## @return: Array[CardData] - Selected cards
func select_cards_from_list(filtered_cards: Array[CardData], num_to_select: int, choice_type: String, valid_card_type: String, _selection_context: String, source_card_data: CardData, game_context: MatchRuntime, optional_selection: bool = false, cancellation_target: InteractionCoordinator.CancellationScope = null, selection_parameters: Dictionary = {}) -> Array[CardData]:
	var selected_cards: Array[CardData] = []
	var choice: String = choice_type.to_lower()
	if choice != "player" and (selection_parameters.has("ChoiceMode") \
			or selection_parameters.has("ChoiceMin") or selection_parameters.has("ChoiceMax")):
		push_error("Effect: choice count controls require Choice$ Player")
		_event_creation_failed = true
		return []

	if choice == "random":
		# Shuffle and take first N cards
		filtered_cards.shuffle()
		for i: int in range(mini(maxi(num_to_select, 0), filtered_cards.size())):
			selected_cards.append(filtered_cards[i])
	elif choice == "player":
		var limits: Dictionary = _player_choice_limits(selection_parameters, num_to_select, filtered_cards.size())
		if limits.is_empty():
			_event_creation_failed = true
			return []
		var minimum: int = limits["min"]
		var maximum: int = limits["max"]
		if minimum > filtered_cards.size() or maximum == 0:
			return []
		var request: SelectionRequest = SelectionRequest.new()\
				.with_pool(filtered_cards)\
				.with_count(maximum)\
				.with_min_count(minimum)\
				.with_max_count(maximum)\
				.with_description(valid_card_type)\
				.with_context("instruction_choice")\
				.with_source_card(source_card_data)
		request.cancellation_target = cancellation_target
		if optional_selection:
			request.optional()
		var result: Variant = await game_context.select_cards(request)
		_event_creation_declined = result == null or (optional_selection and result is Array and result.is_empty())
		# Match cancellation is distinguished from decline by the resolution context.
		if result == null:
			return []
		if not result is Array or result.size() > maximum \
				or (result.size() < minimum and not (optional_selection and result.is_empty())):
			push_error("Effect: invalid player choice count")
			_event_creation_failed = true
			return []
		for card: Variant in result:
			if not card is CardData or card not in filtered_cards or card in selected_cards:
				push_error("Effect: invalid player choice card")
				_event_creation_failed = true
				return []
			selected_cards.append(card)
	else:
		# Default: take first N cards
		for i: int in range(mini(maxi(num_to_select, 0), filtered_cards.size())):
			selected_cards.append(filtered_cards[i])
	
	return selected_cards

## ChoiceMin/ChoiceMax narrow, never replace, the selected mode's range.
static func _player_choice_limits(parameters: Dictionary, requested: int, pool_size: int) -> Dictionary:
	var mode: String = str(parameters.get("ChoiceMode", "Exact")).to_lower()
	if mode not in ["exact", "upto", "atleast"]:
		push_error("Effect: invalid ChoiceMode '" + mode + "'")
		return {}
	var lower_bound: int = 0
	var upper_bound: int = -1
	for key: String in ["ChoiceMin", "ChoiceMax"]:
		if not parameters.has(key):
			continue
		var value: Variant = parameters[key]
		if not value is int and not (value is String and value.is_valid_int()):
			push_error("Effect: " + key + " must resolve to a nonnegative integer")
			return {}
		var number: int = int(value)
		if number < 0:
			push_error("Effect: " + key + " cannot be negative")
			return {}
		if key == "ChoiceMin":
			lower_bound = number
		else:
			upper_bound = number
	var count: int = maxi(requested, 0)
	var minimum: int = count if mode in ["exact", "atleast"] else 0
	var maximum: int = count if mode != "atleast" or requested < 0 \
		else maxi(pool_size, maxi(count, lower_bound))
	minimum = maxi(minimum, lower_bound)
	if upper_bound >= 0:
		maximum = mini(maximum, upper_bound)
	if minimum > maximum:
		push_error("Effect: inconsistent player choice bounds")
		return {}
	return {"min": minimum, "max": mini(maximum, pool_size)}

## Bind target counts when targets are selected, not when the effect resolves.
## Return both the frozen values and the same constraints used for card choices.
static func target_choice_constraints(parameters: Dictionary, source: CardData,
		game: MatchRuntime, pool_size: int) -> Dictionary:
	var values: Dictionary = {}
	for key: String in ["NumCard", "ChoiceMode", "ChoiceMin", "ChoiceMax"]:
		if parameters.has(key):
			values[key] = parameters[key]
	for key: String in ["eventOwner", "eventOwnerRole", "ResolutionContext", "PreviousResult",
			"PowerSourceTarget", "BoundSourceCardData", CardAbility.SOURCE_ZONES]:
		if parameters.has(key):
			values[key] = parameters[key]
	if not values.has(CardAbility.SOURCE_ZONES):
		values[CardAbility.SOURCE_ZONES] = default_source_zones()
	if not values.has("PreviousResult") and values.has("ResolutionContext"):
		values["PreviousResult"] = ResolutionContext.from_parameters(values).previous_result.to_dictionary()
	_resolve_previous_values(values)
	if not InstructionSequence._resolve_power_formulas(values, source, game):
		return {}
	var requested: Variant = values.get("NumCard", 1)
	if not requested is int:
		push_error("Effect: target count must resolve to an integer")
		return {}
	var limits: Dictionary = _player_choice_limits(values, requested, pool_size)
	if limits.is_empty():
		return {}
	var frozen: Dictionary = {"NumCard": requested}
	for key: String in ["ChoiceMode", "ChoiceMin", "ChoiceMax"]:
		if values.has(key):
			frozen[key] = values[key]
	return {"parameters": frozen, "min": limits["min"], "max": limits["max"]}

## Filter and select cards from a list based on effect parameters
## Handles ValidCard filtering and Choice selection.
## @param cards_to_filter: Array[CardData] - Source cards to filter
## @param parameters: Dictionary - Effect parameters (ValidCard, Choice, NumCard, etc.)
## @param origin_zone_str: String - Zone name for error messages
## @param selection_context: String - Context for UI (e.g., "Move Card")
## @param source_card_data: CardData - The card that is the source of this effect
## @param game_context: MatchRuntime - The game context for accessing game state
## @return: Array[CardData] - Filtered and selected cards (empty if none found or cancelled)
func filter_and_select_cards(cards_to_filter: Array[CardData], parameters: Dictionary, origin_zone_str: String, selection_context: String, source_card_data: CardData, game_context: MatchRuntime, optional_selection: bool = false) -> Array[CardData]:
	var valid_card: String = parameters.get("ValidCard", "Card")
	var choice_type: String = parameters.get("Choice", "Random")
	var num_cards: int = parameters.get("NumCard", 1)
	optional_selection = optional_selection or bool(parameters.get("Optional", false)) \
		or not bool(parameters.get("Mandatory", true))
	
	# Filter cards by ValidCard criteria using GameUtility's filtering
	var criteria = GameUtility.parseCriteria(valid_card)
	var filtered_cards: Array[CardData] = []
	for card_data in cards_to_filter:
		if GameUtility.matchesCardDataCriteria(card_data, criteria):
			filtered_cards.append(card_data)
	
	if filtered_cards.is_empty():
		print("⚠️ No valid cards found in ", origin_zone_str, " matching ", valid_card)
		return []
	
	# Limit number of cards to available cards
	var cards_to_select: int = num_cards if choice_type.to_lower() == "player" \
		else mini(maxi(num_cards, 0), filtered_cards.size())
	
	# Select cards using the selection method
	var selected_cards = await select_cards_from_list(
		filtered_cards,
		cards_to_select,
		choice_type,
		valid_card,
		selection_context,
		source_card_data,
		game_context,
		optional_selection,
		ResolutionContext.from_parameters(parameters).cancellation,
		parameters
	)
	
	return selected_cards
