extends RefCounted
class_name PlayerActionRules

const AVAILABLE_COMBAT_REJECTION: String = "Resolve all available fights before ending the turn"

## Model legality and execution shared by scene and scene-free clients.
## Command scheduling, duplicate admission and UI readiness belong to the client.
var _runtime_ref: WeakRef
var _runtime: MatchRuntime:
	get:
		return _runtime_ref.get_ref() as MatchRuntime

func _init(runtime: MatchRuntime) -> void:
	_runtime_ref = weakref(runtime)

func can_issue_commands() -> bool:
	return not _runtime.is_gameplay_cancelled() and not _runtime.finished \
		and not _runtime.playerControlLock.isLocked() and not _runtime.interactions.is_busy() \
		and not _runtime.is_resolving_triggers and _runtime.effect_resolution_depth == 0 \
		and _runtime.event_batch_depth == 0 and not _runtime.resolution.is_checking_state \
		and not _runtime.trigger_queue.is_collecting()

func can_execute() -> bool:
	return can_issue_commands() and _runtime.state_based_defer_depth == 0 \
		and not _runtime.resolution.state_checks_pending and not _runtime.trigger_queue.has_resolvables() \
		and not _runtime.outcomes.has_pending_captures()

func is_source_available(card: CardData) -> bool:
	if not is_instance_valid(card) or not card.playerControlled \
			or card not in _runtime.data.get_cards_in_zone(card.current_zone):
		return false
	if GameZone.is_in_play(card.current_zone):
		return true
	return card.current_zone == GameZone.e.HAND_PLAYER

func validate(command: PlayerCommand, executing: bool = true) -> String:
	if _runtime.is_gameplay_cancelled() or _runtime.finished:
		if command.kind == PlayerCommand.Kind.DECLARE_ATTACKERS:
			command.formation_result = {"status": "CANCELLED", "reason": "Game stopped"}
		return "Game stopped"
	if command.kind in [PlayerCommand.Kind.DECLARE_ATTACKERS, PlayerCommand.Kind.RESOLVE_COMBAT, PlayerCommand.Kind.END_TURN]:
		if command.card != null:
			if command.kind == PlayerCommand.Kind.DECLARE_ATTACKERS:
				command.formation_result = {"status": "STALE_OR_IMPOSSIBLE", "reason": "Unexpected source card"}
			return "Unexpected source card"
		if command.kind == PlayerCommand.Kind.END_TURN and _runtime.combat.has_active_combat():
			return "Resolve active combat before ending the turn"
		if command.kind == PlayerCommand.Kind.END_TURN and _runtime.combat.has_available_combat():
			return AVAILABLE_COMBAT_REJECTION
		if command.kind != PlayerCommand.Kind.END_TURN:
			if not GameZone.is_battlefield_zone(command.destination):
				if command.kind == PlayerCommand.Kind.DECLARE_ATTACKERS:
					command.formation_result = {"status": "STALE_OR_IMPOSSIBLE", "reason": "Invalid combat location"}
				return "Invalid combat location"
			var location: CombatLocationData = _runtime.data.get_combat_location(GameZone.location_index_of(command.destination))
			if location.isCombatResolved.value and not location.isCombatStarted:
				if command.kind == PlayerCommand.Kind.DECLARE_ATTACKERS:
					command.formation_result = {"status": "STALE_OR_IMPOSSIBLE", "reason": "Combat already resolved"}
				return "Combat already resolved"
			if (command.kind == PlayerCommand.Kind.DECLARE_ATTACKERS) == location.isCombatStarted:
				if command.kind == PlayerCommand.Kind.DECLARE_ATTACKERS:
					command.formation_result = {"status": "STALE_OR_IMPOSSIBLE", "reason": "Combat phase changed"}
				return "Combat phase changed"
			if command.kind == PlayerCommand.Kind.DECLARE_ATTACKERS and not location.combat_available:
				command.formation_result = {"status": "STALE_OR_IMPOSSIBLE", "reason": "Combat unavailable"}
				return "Combat unavailable"
			if command.kind == PlayerCommand.Kind.DECLARE_ATTACKERS:
				var formation: Dictionary = command.formation
				if not formation.has("revision") or not formation.get("player_columns") is Dictionary \
						or not formation.get("opponent_columns") is Dictionary:
					command.formation_result = {"status": "STALE_OR_IMPOSSIBLE", "reason": "Missing formation"}
					return command.formation_result["reason"]
				var result: Dictionary = _runtime.combat.validate_formation(
					GameZone.location_index_of(command.destination), formation["player_columns"],
					formation["opponent_columns"], formation["revision"])
				if result["status"] != "VALID":
					command.formation_result = result
					return result["reason"]
		return ""
	if command.extra_deck_slot:
		var slot: ExtraDeckSlot = command.extra_deck_slot
		if command.kind != PlayerCommand.Kind.PLAY or slot not in _runtime.data.get_extra_deck_slots() \
				or command.card != slot.template or not slot.player_owned \
				or slot.casting or slot.refresh_remaining > 0:
			return "Extra deck slot is unavailable"
		if not GameZone.is_player_zone(command.destination) or not GameZone.is_in_play(command.destination):
			return "Invalid play destination"
		return ""
	var card: CardData = command.card
	if not is_instance_valid(card):
		return "Card no longer exists"
	if card.zone_revision != command.source_revision or card.current_zone != command.source_zone \
			or card not in _runtime.data.get_cards_in_zone(card.current_zone):
		return "Card moved"
	if command.kind == PlayerCommand.Kind.ACTIVATE:
		if command.ability == null or command.ability not in card.activated_abilities:
			return "Ability no longer exists"
		if not card.playerControlled and not command.ability.can_be_activated_by_any_player:
			return "You do not control this card"
		if not GameZone.is_in_play(card.current_zone):
			return "Ability source is not in play"
		if executing and (not command.ability.is_available() or not _runtime.payment.canPayAnyActivationCost(command.ability, card)):
			return "Ability is exhausted or its costs cannot be paid"
	elif command.kind in [PlayerCommand.Kind.PLAY, PlayerCommand.Kind.CHANNEL]:
		if not is_source_available(card):
			return "Card is unavailable"
		match command.kind:
			PlayerCommand.Kind.PLAY:
				if not _runtime._canPlayCard(card.current_zone) or not GameZone.is_player_zone(command.destination) or not GameZone.is_in_play(command.destination):
					return "Invalid play destination or source"
			PlayerCommand.Kind.CHANNEL:
				if card.current_zone != GameZone.e.HAND_PLAYER:
					return "Only hand cards can be channelled"
	else:
		return "Unsupported player action"
	return ""

func execute(command: PlayerCommand) -> bool:
	if not can_execute():
		if command.kind == PlayerCommand.Kind.DECLARE_ATTACKERS:
			command.formation_result = {"status": "CANCELLED", "reason": "Game is stopped or busy"}
		print("Player action rejected: game is stopped or busy")
		return false
	var rejection: String = validate(command)
	if not rejection.is_empty():
		print("Player action rejected: ", rejection)
		return false
	var card: CardData = command.card
	match command.kind:
		PlayerCommand.Kind.ACTIVATE:
			return await _runtime.abilities.activateAbility(card, command.ability, _runtime)
		PlayerCommand.Kind.DECLARE_ATTACKERS:
			var formation: Dictionary = command.formation
			command.formation_result = await _runtime.combat.declare_formation(
				GameZone.location_index_of(command.destination), formation["player_columns"],
				formation["opponent_columns"], formation["revision"])
			return command.formation_result["status"] == "COMMITTED"
		PlayerCommand.Kind.RESOLVE_COMBAT:
			await _runtime.combat.resolve_combat(command.destination)
		PlayerCommand.Kind.END_TURN:
			return await _runtime.turns.start_turn(false)
		PlayerCommand.Kind.PLAY:
			if command.extra_deck_slot:
				var result: OperationResult = await _runtime.casting.cast_extra_deck_slot(
					command.extra_deck_slot, command.destination)
				return result.success
			return await _runtime.tryPlayCard(card, command.destination)
		PlayerCommand.Kind.CHANNEL:
			return await _runtime.channel_card(card)
	return not _runtime.is_gameplay_cancelled()
