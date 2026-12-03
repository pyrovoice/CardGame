extends RefCounted
class_name CardMovementCoordinator

const GameEventScript = preload("res://Shared/scripts/Abilities/Events/GameEvent.gd")
const RedirectDamageScript = preload("res://Shared/scripts/Abilities/ReplacementEffects/RedirectDamageReplacement.gd")

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)

func resolve_move(card: CardData, destination: GameZone.e, origin: GameZone.e = GameZone.e.UNKNOWN, index: int = -1, cause: String = "Move", source: CardData = null, context: ResolutionContext = null) -> OperationResult:
	if not card:
		push_error("execute_move_card: cardData is required")
		return OperationResult.new(OperationResult.Status.FAILED)
	var from_zone: GameZone.e = origin if origin != GameZone.e.UNKNOWN else _game.game_data.get_card_zone(card)
	var parameters: Dictionary = {
		"Targets": [card], "OriginZone": from_zone, "DestinationZone": destination,
		"Index": index, "Cause": cause, "dying_card": card, "from_zone": from_zone
	}
	if context:
		parameters["ResolutionContext"] = context
		parameters["eventOwner"] = context.event_owner
		parameters["eventOwnerRole"] = context.owner_role
	var event := GameEventScript.new(EffectType.Type.MOVE_CARD, parameters, source)
	await _game.event_resolver.resolve(event, _game, context.lineage if context else [])
	return event.result

func apply_move(card: CardData, destination: GameZone.e, origin: GameZone.e, index: int = -1, defer_draw_view: bool = false) -> bool:
	if _game.game_data.move_card(card, destination, index) < 0:
		push_error("apply_card_movement: could not move " + card.cardName)
		return false
	if GameZone.is_in_play(origin) and not GameZone.is_in_play(destination):
		_expire_damage_redirections(card)
	if defer_draw_view:
		return true
	if (origin == GameZone.e.DECK_PLAYER and destination == GameZone.e.HAND_PLAYER) or \
			(origin == GameZone.e.DECK_COMMANDER and destination == GameZone.e.HAND_COMMANDER):
		await _game.presentation.move_card(card, origin, destination, index)
	elif GameZone.is_combat_zone(destination) and not GameZone.is_combat_zone(origin):
		await _enter_combat(card, destination, index, origin)
	elif GameZone.is_battlefield_zone(destination):
		await _enter_camp(card, destination, origin)
	elif destination in [GameZone.e.GRAVEYARD_PLAYER, GameZone.e.GRAVEYARD_OPPONENT]:
		await _enter_graveyard(card, destination, origin)
	else:
		await _move_generic(card, destination, origin)
	return true

func unregister_abilities(card: CardData) -> void:
	_expire_damage_redirections(card)
	for ability: TriggeredAbility in card.triggered_abilities:
		ability.unregister_from_game(_game)
	for ability: ActivatedAbility in card.activated_abilities:
		ability.unregister_from_game(_game)
	_remove_continuous_abilities(card)
	card.unsubscribe_from_game_signals(_game)

func _expire_damage_redirections(card: CardData) -> void:
	for replacement: ReplacementEffect in _game.replacements._replacement_effects.duplicate():
		if is_instance_of(replacement, RedirectDamageScript) and (replacement.source_card_data == card or replacement.protected_card.get_ref() == card):
			replacement.expire()

func _apply_continuous_abilities(card: CardData) -> void:
	for ability: StaticAbility in card.static_abilities:
		ability.apply_to_game(_game)
	for ability: ReplacementAbility in card.replacement_abilities:
		ability.apply_to_game(_game)

func _remove_continuous_abilities(card: CardData) -> void:
	for ability: StaticAbility in card.static_abilities:
		ability.remove_from_game(_game)
	for ability: ReplacementAbility in card.replacement_abilities:
		ability.remove_from_game(_game)

func _enter_camp(card: CardData, destination: GameZone.e, origin: GameZone.e) -> void:
	var entering_play: bool = not GameZone.is_in_play(origin)
	await _game.presentation.move_card(card, origin, destination, -1)
	if _game.is_gameplay_cancelled() or not entering_play:
		return
	await _game.emit_game_event(TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, card)
	if _game.is_gameplay_cancelled():
		return
	_apply_continuous_abilities(card)

func _enter_graveyard(card: CardData, destination: GameZone.e, origin: GameZone.e) -> void:
	await _game.presentation.move_card(card, origin, destination, -1)
	if _game.is_gameplay_cancelled():
		return
	if GameZone.is_in_play(origin):
		# Publish death before disconnecting so the card's own death triggers can queue.
		_game.emit_game_event(TriggeredAbility.GameEventType.CARD_DIED, card)
		for ability: TriggeredAbility in card.triggered_abilities:
			ability.unregister_from_game(_game)
		for ability: ActivatedAbility in card.activated_abilities:
			ability.unregister_from_game(_game)
		_remove_continuous_abilities(card)
	card.unsubscribe_from_game_signals(_game)
	_game.presentation.destroy_card(card)

func _enter_combat(card: CardData, destination: GameZone.e, index: int, origin: GameZone.e) -> void:
	var entering_play: bool = not GameZone.is_in_play(origin)
	await _game.presentation.move_card(card, origin, destination, index)
	if _game.is_gameplay_cancelled():
		return
	_game.card_changed_zones.emit(card, origin, destination)
	if entering_play:
		await _game.emit_game_event(TriggeredAbility.GameEventType.CARD_ENTERED_PLAY, card)
		if _game.is_gameplay_cancelled():
			return
		_apply_continuous_abilities(card)

func _move_generic(card: CardData, destination: GameZone.e, origin: GameZone.e) -> void:
	await _game.presentation.move_card(card, origin, destination, -1)
	if _game.is_gameplay_cancelled():
		return
	if GameZone.is_in_play(origin):
		_remove_continuous_abilities(card)
	_game.card_changed_zones.emit(card, origin, destination)
