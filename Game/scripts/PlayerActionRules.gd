extends RefCounted
class_name PlayerActionRules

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
	if card.current_zone == GameZone.e.EXTRA_DECK_PLAYER:
		return card.is_extra_deck_slot and card.refresh_remaining == 0
	return card.current_zone in [GameZone.e.HAND_PLAYER, GameZone.e.EXTRA_DECK_PLAYER]

func validate(command: PlayerCommand, executing: bool = true) -> String:
	if _runtime.is_gameplay_cancelled() or _runtime.finished:
		return "Game stopped"
	if command.kind in [PlayerCommand.Kind.DECLARE_ATTACKERS, PlayerCommand.Kind.RESOLVE_COMBAT, PlayerCommand.Kind.END_TURN]:
		if command.card != null:
			return "Unexpected source card"
		if command.kind == PlayerCommand.Kind.END_TURN and _runtime.combat.has_active_combat():
			return "Resolve active combat before ending the turn"
		if command.kind == PlayerCommand.Kind.END_TURN:
			for index: int in range(_runtime.data.combatLocationDatas.size()):
				var location: CombatLocationData = _runtime.data.get_combat_location(index)
				if not location.isCombatResolved.value and not _runtime.combat.is_player_formation_valid(index):
					return "Invalid combat formation: correct assignments before starting combat"
		if command.kind != PlayerCommand.Kind.END_TURN:
			if not GameZone.is_combat_zone(command.destination):
				return "Invalid combat location"
			var location: CombatLocationData = _runtime.data.get_combat_location(GameZone.location_index_of(command.destination))
			if location.isCombatResolved.value and not location.isCombatStarted:
				return "Combat already resolved"
			if (command.kind == PlayerCommand.Kind.DECLARE_ATTACKERS) == location.isCombatStarted:
				return "Combat phase changed"
			if command.kind == PlayerCommand.Kind.DECLARE_ATTACKERS and not location.combat_available:
				return "Combat unavailable"
			if command.kind == PlayerCommand.Kind.DECLARE_ATTACKERS \
					and not _runtime.combat.is_player_formation_valid(GameZone.location_index_of(command.destination)):
				return "Invalid combat formation: correct assignments before starting combat"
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
	elif command.kind in [PlayerCommand.Kind.PLAY, PlayerCommand.Kind.ADVANCE, PlayerCommand.Kind.RETREAT, PlayerCommand.Kind.CHANNEL]:
		if not is_source_available(card):
			return "Card is unavailable"
		match command.kind:
			PlayerCommand.Kind.PLAY:
				if not _runtime._canPlayCard(card.current_zone) or not GameZone.is_player_zone(command.destination) or not GameZone.is_in_play(command.destination):
					return "Invalid play destination or source"
			PlayerCommand.Kind.CHANNEL:
				if card.current_zone != GameZone.e.HAND_PLAYER:
					return "Only hand cards can be channelled"
			PlayerCommand.Kind.ADVANCE, PlayerCommand.Kind.RETREAT:
				var advance: bool = command.kind == PlayerCommand.Kind.ADVANCE
				var reposition: bool = advance and command.combat_column >= 0 \
					and GameZone.is_combat_zone(card.current_zone) and card.current_zone == command.destination
				if not GameZone.is_player_zone(command.destination) \
						or (advance and (not GameZone.is_combat_zone(command.destination) \
							or (not GameZone.is_camp_zone(card.current_zone) and not reposition))) \
						or (not advance and (not GameZone.is_combat_zone(card.current_zone) or not GameZone.is_camp_zone(command.destination))):
					return "Invalid movement destination or source"
				if GameZone.location_index_of(card.current_zone) != GameZone.location_index_of(command.destination):
					return "Invalid combat location"
				if advance:
					var columns: Array[int] = _runtime.combat.get_player_placement_columns(
						card, GameZone.location_index_of(command.destination)) if command.combat_column >= 0 \
						else _runtime.combat.get_player_assignment_columns(card, GameZone.location_index_of(command.destination))
					if columns.is_empty() or (command.combat_column >= 0 and command.combat_column not in columns):
						return "Invalid combat assignment"
					if command.combat_column >= 0:
						if command.placement_snapshot.is_empty():
							command.placement_snapshot = _runtime.movement.capture_player_placement(
								card, command.destination, command.combat_column)
						elif not _runtime.movement.is_player_placement_snapshot_current(
								card, command.destination, command.combat_column, command.placement_snapshot):
							return "Combat placement changed"
						if command.placement_snapshot.is_empty():
							return "Invalid combat assignment"
				elif _runtime.data.get_combat_location(GameZone.location_index_of(card.current_zone)).isCombatStarted:
					return "Combat positions are locked"
				elif not _runtime.combat.can_retreat_player_assignment(card, GameZone.location_index_of(card.current_zone)):
					return "Retreat would invalidate combat assignments"
	else:
		return "Unsupported player action"
	return ""

func execute(command: PlayerCommand) -> bool:
	if not can_execute():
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
			return await _runtime.combat.declare_attackers(command.destination)
		PlayerCommand.Kind.RESOLVE_COMBAT:
			await _runtime.combat.resolve_combat(command.destination)
		PlayerCommand.Kind.END_TURN:
			await _runtime.turns.start_turn()
		PlayerCommand.Kind.PLAY:
			return await _runtime.tryPlayCard(card, command.destination)
		PlayerCommand.Kind.CHANNEL:
			return await _runtime.channel_card(card)
		PlayerCommand.Kind.ADVANCE, PlayerCommand.Kind.RETREAT:
			var had_attacked: bool = card.hasAttackedThisTurn
			if command.kind == PlayerCommand.Kind.ADVANCE:
				var column: int = command.combat_column
				if column < 0:
					var columns: Array[int] = _runtime.combat.get_player_assignment_columns(
						card, GameZone.location_index_of(command.destination))
					if columns.is_empty():
						return false
					# Legacy drops had no placement prompt and appended at the right.
					column = columns.back()
				card.hasAttackedThisTurn = true
				var request := MoveRequest.new(card, command.destination)
				request.origin = command.source_zone
				request.combat_column = column
				request.player_assignment = true
				request.player_placement_snapshot = command.placement_snapshot
				var result: OperationResult = await _runtime.movement.resolve_move(request)
				var record: Dictionary = result.events.back() if not result.events.is_empty() else {}
				var details: Dictionary = record.get("data", {})
				var assigned: bool = result.success and not result.was_replaced \
					and not _runtime.is_gameplay_cancelled() and card in result.affected_cards \
					and record.get("event_type") == EffectType.Type.MOVE_CARD and record.get("success", false) \
					and details.get("target") == card and details.get("origin_zone") == command.source_zone \
					and details.get("destination_zone") == command.destination \
					and details.get("player_assignment_column", -1) == column
				if not assigned:
					card.hasAttackedThisTurn = had_attacked
					card.dirty_data.emit()
				return assigned
			var moved: bool = await _runtime.execute_move_card(card, command.destination)
			if not moved:
				card.hasAttackedThisTurn = had_attacked
				card.dirty_data.emit()
			return moved
	return not _runtime.is_gameplay_cancelled()
