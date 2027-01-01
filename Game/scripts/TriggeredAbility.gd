extends CardAbility
class_name TriggeredAbility

## Triggered ability that automatically responds to game events
## Registers itself to game signals when enabled
## Independent visible/invisible effects use LingeringEffectController and
## LingeringEffect, which reuse this class's signal and condition infrastructure.

enum GameEventType {
	ATTACK_DECLARED,      # First-click attacker declaration, before the combat response window
	CARD_DIED,            # When this or another card dies
	CARD_ENTERED_PLAY,    # When this or another card enters play
	CARD_DRAWN,           # When a card is drawn
	CARD_CHANGED_ZONES,   # When a card changes zones (origin/destination)
	DAMAGE_DEALT,         # When damage is dealt
	TURN_STARTED,         # At the start of a turn
	SPELL_CAST,           # When a spell is cast
	END_OF_TURN,          # At end of turn
	BEGINNING_OF_TURN,    # At beginning of turn
	END_OF_TURN_CLEANUP,  # After end of turn, for temporary effects and lingering expiry.
	STRIKE,               # Creature strikes
	CARD_CHANNELED,       # When a card is channeled from hand
	END_OF_COMBAT,        # After all combat in a zone is resolved
	OPPONENT_TURN_END,    # After the opponent AI finishes its main phase
	BEFORE_STRIKE,        # Before any strikes at a location
	ON_REST,              # A creature rests in its location's camp
	CARD_HEALED,          # A creature has damage removed by a healing effect
	COUNTDOWN_REACHED_ZERO,  # A card's Countdown charge counter reached zero (fires before it's sacrificed)
	SUBTYPE_ADDED,
	FIGHT_WON,            # A participating creature's controller won this fight
}

enum TriggerCondition {
	ORIGIN,                  # Origin zone for movement triggers
	DESTINATION,             # Destination zone for movement triggers
	VALID_CARD,              # Filter for which cards trigger this ability
	VALID_ACTIVATING_PLAYER, # Filter for which player's actions trigger this
	TRIGGER_ZONES,           # Zones where this ability is active
	PHASE,                   # Phase condition for turn-based triggers
	CONDITION,               # Additional conditions for triggering
	SUBTYPE,
	ORIGIN_LOCATION,
	RESOLUTION_CONDITION,
}

# Mapping from GameEventType to game.gd signal names
const EVENT_TO_SIGNAL = {
	GameEventType.ATTACK_DECLARED: "attack_declared",
	GameEventType.CARD_DIED: "card_died",
	GameEventType.CARD_ENTERED_PLAY: "card_entered_play",
	GameEventType.CARD_DRAWN: "card_drawn",
	GameEventType.CARD_CHANGED_ZONES: "card_changed_zones",
	GameEventType.DAMAGE_DEALT: "damage_dealt",
	GameEventType.TURN_STARTED: "turn_started",
	GameEventType.SPELL_CAST: "spell_cast",
	GameEventType.END_OF_TURN: "end_of_turn",
	GameEventType.BEGINNING_OF_TURN: "beginning_of_turn",
	GameEventType.END_OF_TURN_CLEANUP: "end_of_turn_cleanup",
	GameEventType.STRIKE: "strike",
	GameEventType.CARD_CHANNELED: "card_channeled",
	GameEventType.END_OF_COMBAT: "end_of_combat",
	GameEventType.OPPONENT_TURN_END: "opponent_turn_ended",
	GameEventType.ON_REST: "card_rested",
	GameEventType.BEFORE_STRIKE: "before_strike",
	GameEventType.CARD_HEALED: "card_healed",
	GameEventType.COUNTDOWN_REACHED_ZERO: "countdown_reached_zero",
	GameEventType.SUBTYPE_ADDED: "subtype_added",
}

var game_event_trigger: GameEventType
var game_ref: WeakRef  # Reference to game node
var trigger_conditions: Dictionary = {}  # Conditions that must be met (ValidCards, Self, etc.)

## Split Execute$ instructions retain their individual queue entries. Only their
## presentation is shared, once per synchronous signal delivery.
class PresentationTicket extends RefCounted:
	var acknowledged: bool = false

class PresentationGroup extends RefCounted:
	var last_member: int = -1
	var ticket: PresentationTicket

	func for_member(index: int) -> PresentationTicket:
		if ticket == null or index <= last_member:
			ticket = PresentationTicket.new()
		last_member = index
		return ticket

var presentation_group: PresentationGroup
var presentation_member: int = 0

func is_player_facing() -> bool:
	return effect_is_player_facing(effect_type, effect_parameters)

static func effect_is_player_facing(type: EffectType.Type, parameters: Dictionary) -> bool:
	if type not in [
		EffectType.Type.RELIC_DURABILITY_TICK, EffectType.Type.COUNTDOWN_TICK,
		EffectType.Type.CHANGE_ART, EffectType.Type.NONE,
	]:
		return true
	# Hide art-only bookkeeping, not a gameplay instruction following it.
	for prefix: String in ["subAbility", "alternativeResolve"]:
		var nested_type: String = parameters.get(prefix + "_effect_type", "")
		if not nested_type.is_empty() and effect_is_player_facing(
				EffectType.string_to_type(nested_type), parameters.get(prefix + "_parameters", {})):
			return true
	return false

func _event_callback() -> Callable:
	if game_event_trigger in [GameEventType.CARD_DRAWN, GameEventType.CARD_HEALED, GameEventType.DAMAGE_DEALT, GameEventType.SUBTYPE_ADDED]:
		return _on_contextual_event
	return _on_game_event

func _init(p_owner: CardData, p_trigger: GameEventType, p_effect: EffectType.Type, game: Object = null):
	super(p_owner)
	game_event_trigger = p_trigger
	effect_type = p_effect
	
	# Connect to game signals immediately if game is provided
	if game:
		register_to_game(game)

## Builder methods

func with_trigger_condition(condition_key: String, condition_value) -> TriggeredAbility:
	"""Add a trigger condition (ValidCards, Self, etc.)"""
	trigger_conditions[condition_key] = condition_value
	return self

func expected_source_zones() -> Array:
	var zones: Variant = trigger_conditions.get(TriggerCondition.TRIGGER_ZONES, [])
	if zones is Array and not zones.is_empty():
		return zones.duplicate()
	# An unrestricted programmatic trigger can listen in every known zone.
	var all_zones: Array = GameZone.e.values()
	all_zones.erase(GameZone.e.UNKNOWN)
	return all_zones

func register_to_game(host: Object):
	var game: MatchRuntime = MatchContext.from_host(host)
	"""Register this ability to listen to the appropriate game signal"""
	game_ref = weakref(game)
	if game_event_trigger == GameEventType.FIGHT_WON:
		if refreshes_on_turn_start and not game.is_connected("between_turns", _on_refresh_signal):
			game.connect("between_turns", _on_refresh_signal)
		return
	
	var signal_name = EVENT_TO_SIGNAL.get(game_event_trigger, "")
	if signal_name.is_empty():
		print("❌ Unknown trigger type for ability: ", game_event_trigger)
		return
	
	# Check if signal exists on game node
	if not game.has_signal(signal_name):
		print("❌ Game node missing signal: ", signal_name)
		return
	
	# Connect to the signal
	var callback: Callable = _event_callback()
	if not game.is_connected(signal_name, callback):
		game.connect(signal_name, callback)
	if game_event_trigger == GameEventType.CARD_CHANGED_ZONES and _has_combat_destination_filter():
		if not game.attack_declared.is_connected(_on_combatant_declared):
			game.attack_declared.connect(_on_combatant_declared)
	
	if refreshes_on_turn_start and not game.is_connected("between_turns", _on_refresh_signal):
		game.connect("between_turns", _on_refresh_signal)

func unregister_from_game(host: Object):
	var game: MatchRuntime = MatchContext.from_host(host)
	"""Disconnect from game signal (called when card leaves play or is destroyed)"""
	var signal_name = EVENT_TO_SIGNAL.get(game_event_trigger, "")
	var callback: Callable = _event_callback()
	if not signal_name.is_empty() and game.has_signal(signal_name) and game.is_connected(signal_name, callback):
		game.disconnect(signal_name, callback)
	if game.attack_declared.is_connected(_on_combatant_declared):
		game.attack_declared.disconnect(_on_combatant_declared)
	
	if game.is_connected("between_turns", _on_refresh_signal):
		game.disconnect("between_turns", _on_refresh_signal)

## Signal callback

func _on_refresh_signal() -> void:
	refresh()

func _on_contextual_event(event_card_data: CardData, event_details: Dictionary) -> void:
	_queue_game_event(event_card_data, null, null, event_details)

func _has_combat_destination_filter() -> bool:
	for part: String in str(trigger_conditions.get(TriggerCondition.DESTINATION, "")).split(","):
		if part.strip_edges() == "Combat":
			return true
	return false

func _on_combatant_declared(card: CardData) -> void:
	if not is_instance_valid(card):
		return
	var game: MatchRuntime = game_ref.get_ref() if game_ref else null
	if not game:
		return
	var physical: GameZone.e = card.current_zone
	var index: int = GameZone.location_index_of(physical)
	if index < 0:
		return
	var selector: GameZone.e = GameZone.combat_zone_for(index, GameZone.is_player_zone(physical))
	var prepared: Dictionary = _prepare_game_event(card, physical, selector, {
		"OriginLocationIndex": index, "zone_revision": card.zone_revision,
		"participation_revision": game.game_data.get_participation_revision(card),
	})
	if not prepared.is_empty():
		prepared["context"]["EventContext"]["event_type"] = GameEventType.ATTACK_DECLARED
		enqueue_prepared_event(prepared)

func _on_game_event(event_card_data: CardData = null, from_zone = null, to_zone = null):
	"""Called when the relevant game event fires
	
	Note: Some signals emit additional parameters (e.g., card_changed_zones emits from_zone and to_zone).
	These are used for Origin$ and Destination$ condition checking.
	"""
	var event_details: Dictionary = {}
	if from_zone != null:
		event_details["origin_zone"] = from_zone
		event_details["OriginLocationIndex"] = GameZone.location_index_of(from_zone)
	elif game_event_trigger == GameEventType.CARD_DIED and event_card_data:
		var event_game: MatchRuntime
		if game_ref:
			event_game = game_ref.get_ref() as MatchRuntime
		var event_lki: LastKnownInformation
		if event_game:
			event_lki = event_game.game_data.card_history.last_battlefield(event_card_data)
		event_details["OriginLocationIndex"] = event_lki.location_index if event_lki != null else -1
	if to_zone != null:
		event_details["destination_zone"] = to_zone
	if event_card_data:
		var game: MatchRuntime = game_ref.get_ref() if game_ref else null
		event_details["zone_revision"] = game.zone_event_revision \
			if game_event_trigger == GameEventType.CARD_CHANGED_ZONES and game and game.zone_event_revision >= 0 \
			else event_card_data.zone_revision
		if game and game_event_trigger == GameEventType.ATTACK_DECLARED:
			event_details["participation_revision"] = game.game_data.get_participation_revision(event_card_data)
	_queue_game_event(event_card_data, from_zone, to_zone, event_details)

func _queue_game_event(event_card_data: CardData, from_zone, to_zone, event_details: Dictionary) -> void:
	var prepared: Dictionary = _prepare_game_event(event_card_data, from_zone, to_zone, event_details)
	enqueue_prepared_event(prepared)

func prepare_fight_won(zone: GameZone.e) -> Dictionary:
	return _prepare_game_event(null, zone, null, {
		"origin_zone": zone, "OriginLocationIndex": GameZone.location_index_of(zone),
	})

func _prepare_game_event(event_card_data: CardData, from_zone, to_zone, event_details: Dictionary) -> Dictionary:
	# Advance even when unavailable/filtered, so separate emissions never share
	# an acknowledgement merely because some instructions did not enqueue.
	var ticket: PresentationTicket = presentation_group.for_member(presentation_member) \
		if presentation_group else PresentationTicket.new()
	var owner = get_owner()
	if not owner:
		return {}  # Owner was destroyed
	
	if not is_available():
		return {}  # Exhausted (or used up, if one-time) - skip firing until refreshed
	
	var game = game_ref.get_ref() if game_ref else null
	if not game:
		return {}  # Game was destroyed (shouldn't happen)
	
	# Check if trigger conditions are met
	if not _check_trigger_conditions(owner, event_card_data, game, from_zone, to_zone):
		return {}
	var subtype_filter: String = trigger_conditions.get(TriggerCondition.SUBTYPE, "")
	if not subtype_filter.is_empty() and event_details.get("subtype", "") != subtype_filter:
		return {}
	
	# Package the event context
	var event_context: Dictionary = {"EventContext": event_details.duplicate(true)}
	if game.event_resolution_context:
		event_context["ResolutionContext"] = game.event_resolution_context.for_trigger()
	event_context[CardAbility.SOURCE_ZONES] = expected_source_zones()
	event_context["TriggerPresentationTicket"] = ticket
	var combat_context: Dictionary = game.combat.ending_context()
	if not combat_context.is_empty():
		event_context["CombatEndingContext"] = combat_context
	event_context["EventContext"]["event_type"] = game_event_trigger
	event_context["EventContext"]["affected_card"] = event_card_data
	var source_metadata: Dictionary = _source_event_metadata(owner, event_card_data, game)
	for key: String in ["SourceLocationIndex", "SourceControllerIsPlayer", "SourceControllerRole"]:
		event_context["EventContext"].erase(key)
	event_context["EventContext"].merge(source_metadata, true)
	# The ability controller is fixed when it triggers, including its own death.
	if source_metadata.has("SourceControllerIsPlayer"):
		var controller_is_player: bool = bool(source_metadata["SourceControllerIsPlayer"])
		event_context["eventOwner"] = Effect.GameEventScript.Owner.PLAYER if controller_is_player else Effect.GameEventScript.Owner.OPPONENT
		event_context["eventOwnerRole"] = "" if controller_is_player else source_metadata["SourceControllerRole"]
	if event_card_data:
		event_context["TriggeredCardData"] = event_card_data
	return {"owner": owner, "context": event_context}

func enqueue_prepared_event(prepared: Dictionary, pending_index: int = -1) -> void:
	if prepared.is_empty():
		return
	var game: MatchRuntime = game_ref.get_ref() if game_ref else null
	if not game:
		return
	var owner: CardData = prepared["owner"]
	var event_context: Dictionary = prepared["context"]
	var ability_desc = event_to_string(game_event_trigger) + " -> " + EffectType.type_to_string(effect_type)
	print("⚡ [TRIGGER] ", owner.cardName, " ability triggered: ", ability_desc)
	var immediate: bool = effect_type in [EffectType.Type.RELIC_DURABILITY_TICK,
		EffectType.Type.COUNTDOWN_TICK, EffectType.Type.CHANGE_ART] and not is_player_facing()
	if immediate and pending_index < 0:
		game.trigger_queue.add_immediate(owner, self, event_context)
	else:
		game.trigger_queue.add_resolvable(owner, self, event_context, not immediate, pending_index)
	mark_exhausted()

func _source_event_metadata(source: CardData, _event_card_data: CardData,
		game: MatchRuntime) -> Dictionary:
	var source_view: SourceCardView = SourceCardView.resolve(source, game, expected_source_zones())
	if not source_view:
		return {}
	return {
		"SourceLocationIndex": source_view.location_index,
		"SourceControllerIsPlayer": source_view.player_controlled,
		"SourceControllerRole": source_view.lieutenant_role,
	}

func _check_trigger_conditions(cardData: CardData, event_card_data: CardData, game: MatchRuntime, from_zone = null, to_zone = null) -> bool:
	"""Check if the trigger conditions for this ability are met"""
	var source_zones: Array = expected_source_zones()
	var source_view: SourceCardView = SourceCardView.resolve(cardData, game, source_zones)
	if game_event_trigger == GameEventType.FIGHT_WON:
		var combat_context: Dictionary = game.combat.ending_context()
		if not source_view or not source_view.is_live or not game.combat.did_fight(cardData) \
				or int(combat_context.get("winner", 0)) != (1 if source_view.player_controlled else -1):
			return false
	var skip_zone_check_for_own_death = (game_event_trigger == GameEventType.CARD_DIED and
		event_card_data == cardData)
	
	var trigger_zones = trigger_conditions.get(TriggerCondition.TRIGGER_ZONES, [])
	if not skip_zone_check_for_own_death and trigger_zones is Array and trigger_zones.size() > 0:
		var active_zone: GameZone.e = game.game_data.get_card_zone(cardData)
		var active_in_zone: bool = _card_in_trigger_zones(cardData, active_zone, trigger_zones, game)
		if game_event_trigger == GameEventType.CARD_CHANGED_ZONES \
				and event_card_data == cardData and from_zone != null and to_zone != null:
			active_in_zone = active_in_zone \
				or _card_in_trigger_zones(cardData, from_zone, trigger_zones, game) \
				or _card_in_trigger_zones(cardData, to_zone, trigger_zones, game)
		elif game_event_trigger == GameEventType.CARD_CHANNELED \
				and event_card_data == cardData and active_zone == GameZone.e.UNKNOWN:
			active_in_zone = GameZone.e.HAND_PLAYER in trigger_zones
		if not active_in_zone:
			return false
		# Fighters have returned to camp before this event. Both sides at the
		# completed location listen, never cards at another location.
		if game_event_trigger == GameEventType.END_OF_COMBAT and from_zone != null \
				and trigger_conditions.get(TriggerCondition.CONDITION, "") != "Self.Fought+ThisCombat":
			if GameZone.location_index_of(active_zone) != GameZone.location_index_of(from_zone):
				return false

	if game_event_trigger == GameEventType.BEFORE_STRIKE:
		var owner_zone: GameZone.e = game.game_data.get_card_zone(cardData)
		if from_zone == null or game.game_data.get_combat_column(cardData) < 0:
			return false
		if GameZone.location_index_of(owner_zone) != GameZone.location_index_of(from_zone):
			return false
	
	# Check Origin condition for zone changes (e.g., "Origin$ Hand")
	var origin_filter = trigger_conditions.get(TriggerCondition.ORIGIN, "")
	if origin_filter != "" and from_zone != null:
		if not _matches_transition_zone(from_zone, origin_filter, source_view):
			return false
	
	# Check Destination condition for zone changes (e.g., "Destination$ Combat")
	var destination_filter = trigger_conditions.get(TriggerCondition.DESTINATION, "")
	if destination_filter != "" and to_zone != null:
		if not _matches_transition_zone(to_zone, destination_filter, source_view):
			# Debug logging for Elusive destination check
			var owner = get_owner()
			if owner and owner.cardName == "Grave Whisperer":
				print("🔍 [ELUSIVE] Destination filter '", destination_filter, "' did not match zone: ", GameZone.get_as_string(to_zone))
			return false

	var origin_location: String = trigger_conditions.get(TriggerCondition.ORIGIN_LOCATION, "")
	if origin_location == "Source":
		var origin_index: int = GameZone.location_index_of(from_zone) if from_zone != null else -1
		if game_event_trigger == GameEventType.CARD_DIED and event_card_data:
			var event_lki: LastKnownInformation = game.game_data.card_history.last_battlefield(event_card_data)
			if event_lki == null:
				push_warning("TriggeredAbility: death event has no battlefield exit snapshot")
				return false
			origin_index = event_lki.location_index
		var source_index: int = source_view.location_index if source_view else -1
		if origin_index < 0 or origin_index != source_index:
			return false
			
	var valid_card_filter = trigger_conditions.get(TriggerCondition.VALID_CARD, "")
	if valid_card_filter != "":
		# Special case: "Card.Self" means only this card can trigger this ability
		if valid_card_filter == "Card.Self":
			# Phase-type events (end of turn, end of combat) emit no event card — zone check is the scope limiter
			if event_card_data != null and event_card_data != cardData:
				return false
		else:
			# Check if event card matches the filter (works with CardData directly)
			if not event_card_data:
				return false  # No card to validate against
			
			# Death is delivered after battlefield effects have been removed.
			# Keep the actual card as the candidate for identity-based filters.
			var single_card: Array[CardData] = [event_card_data]
			var event_view: SourceCardView
			if game_event_trigger == GameEventType.CARD_DIED:
				var event_lki: LastKnownInformation = game.game_data.card_history.last_battlefield(event_card_data)
				event_view = SourceCardView.from_snapshot(
					event_card_data, event_lki)
				if not event_view:
					push_error("TriggeredAbility: death event has no battlefield exit snapshot")
					return false
			if not CardFilter.select(valid_card_filter, single_card, cardData, event_view,
					_trigger_filter_evaluation()).has(event_card_data):
				return false
	
	# Check "Condition" field (e.g., "Self.Attacked+ThisTurn")
	var condition_str = trigger_conditions.get(TriggerCondition.CONDITION, "")
	if condition_str != "":
		# Use AbilityManager to evaluate the condition
		var condition_met: bool = game.abilities.evaluateCondition(
			condition_str, cardData, game, null, source_zones)
		if not condition_met:
			return false
	
	return true

func _card_in_trigger_zones(card: CardData, zone: GameZone.e, zones: Array, game: MatchRuntime) -> bool:
	for selector: Variant in zones:
		if selector is int and game.game_data.card_matches_zone_selector(card, zone, selector):
			return true
	return false

func _trigger_filter_evaluation() -> Dictionary:
	return {}

func _matches_transition_zone(zone: GameZone.e, filters: String,
		source_view: SourceCardView) -> bool:
	for filter: String in filters.split(","):
		filter = filter.strip_edges()
		if filter == "Created" and zone == GameZone.e.UNKNOWN:
			return true
		if filter == "Graveyard.Controller":
			if source_view and zone == (GameZone.e.GRAVEYARD_PLAYER if source_view.player_controlled else GameZone.e.GRAVEYARD_OPPONENT):
				return true
		elif filter == "Graveyard.Opponent":
			if source_view and zone == (GameZone.e.GRAVEYARD_OPPONENT if source_view.player_controlled else GameZone.e.GRAVEYARD_PLAYER):
				return true
		elif filter != "Created" and GameZone.matches_zone_filter(zone, filter):
			return true
	return false

## Helper methods

static func event_to_string(event: GameEventType) -> String:
	"""Convert GameEventType to string"""
	match event:
		GameEventType.SUBTYPE_ADDED:
			return "SubtypeAdded"
		GameEventType.ATTACK_DECLARED:
			return "AttackDeclared"
		GameEventType.CARD_DIED:
			return "CardDied"
		GameEventType.CARD_ENTERED_PLAY:
			return "CardEnteredPlay"
		GameEventType.CARD_DRAWN:
			return "CardDrawn"
		GameEventType.CARD_CHANGED_ZONES:
			return "ChangedZone"
		GameEventType.CARD_CHANNELED:
			return "CardChanneled"
		GameEventType.DAMAGE_DEALT:
			return "DamageDealt"
		GameEventType.TURN_STARTED:
			return "TurnStarted"
		GameEventType.SPELL_CAST:
			return "SpellCast"
		GameEventType.END_OF_TURN:
			return "EndOfTurn"
		GameEventType.BEGINNING_OF_TURN:
			return "BeginningOfTurn"
		GameEventType.END_OF_TURN_CLEANUP:
			return "EndOfTurnCleanup"
		GameEventType.STRIKE:
			return "Strike"
		GameEventType.ON_REST:
			return "Rest"
		GameEventType.BEFORE_STRIKE:
			return "BeforeStrike"
		GameEventType.FIGHT_WON:
			return "FightWon"
		GameEventType.CARD_HEALED:
			return "CardHealed"
		GameEventType.COUNTDOWN_REACHED_ZERO:
			return "CountdownReachedZero"
	return "Unknown"

static func string_to_event(event_str: String) -> GameEventType:
	"""Convert string to GameEventType"""
	match event_str:
		"SubtypeAdded":
			return GameEventType.SUBTYPE_ADDED
		"AttackDeclared":
			return GameEventType.ATTACK_DECLARED
		"CardDied":
			return GameEventType.CARD_DIED
		"CardEnteredPlay", "Enters":
			return GameEventType.CARD_ENTERED_PLAY
		"CardDrawn":
			return GameEventType.CARD_DRAWN
		"CardChanneled":
			return GameEventType.CARD_CHANNELED
		"DamageDealt":
			return GameEventType.DAMAGE_DEALT
		"TurnStarted":
			return GameEventType.TURN_STARTED
		"SpellCast":
			return GameEventType.SPELL_CAST
		"EndOfTurn":
			return GameEventType.END_OF_TURN
		"BeginningOfTurn":
			return GameEventType.BEGINNING_OF_TURN
		"EndOfTurnCleanup":
			return GameEventType.END_OF_TURN_CLEANUP
		"Rest":
			return GameEventType.ON_REST
		"BeforeStrike":
			return GameEventType.BEFORE_STRIKE
		"CardHealed":
			return GameEventType.CARD_HEALED
		"CountdownReachedZero":
			return GameEventType.COUNTDOWN_REACHED_ZERO
	return GameEventType.CARD_ENTERED_PLAY  # Default
