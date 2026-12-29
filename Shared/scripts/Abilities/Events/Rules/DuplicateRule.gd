extends "res://Shared/scripts/Abilities/Events/EventRule.gd"

func apply(game_context: MatchRuntime) -> Array[CardData]:
	if not require_owner():
		return []
	var source: CardData = event.source
	var amount: int = resolve_numeric(event.parameters.get("Amount", 0))
	var duplicate_keyword: String = str(event.parameters.get("DuplicateKeyword", ""))
	if not source or not GameZone.is_in_play(game_context.game_data.get_card_zone(source)) \
			or amount <= 0 or not source.has_keyword(duplicate_keyword):
		push_error("DuplicateEvent: source, count, or keyword is invalid")
		application_succeeded = false
		return []
	var template: CardData = CardLoaderAL.getCardByName(source.cardName)
	if not template:
		template = CardLoaderAL.duplicateCardScript(source)
	if not template:
		push_error("DuplicateEvent: could not copy " + source.cardName)
		application_succeeded = false
		return []
	_strip_duplicate(template, duplicate_keyword)
	var ephemeral_keyword: Keyword = KeywordRegistry.get_keyword("Ephemeral")
	if not ephemeral_keyword:
		push_error("DuplicateEvent: Ephemeral keyword is not registered")
		application_succeeded = false
		return []
	var destination: GameZone.e = _controller_hand(source, game_context)
	var copies: Array[CardData] = []
	for _copy_index: int in range(amount):
		var copy_template: CardData = CardLoaderAL.duplicateCardScript(template)
		if not copy_template:
			push_error("DuplicateEvent: could not create a fresh copy template")
			application_succeeded = false
			break
		copy_template.goldCost = 0
		copy_template.add_keyword(ephemeral_keyword.get_keyword_name())
		for ability: CardAbility in ephemeral_keyword.register_abilities(copy_template):
			copy_template.add_ability(ability)
		var copy: CardData = game_context.createCardData(
			copy_template, destination, source.playerOwned, null, source.lieutenant_role)
		if not copy:
			push_error("DuplicateEvent: could not put a copy in its controller's hand")
			application_succeeded = false
			break
		copy.playerControlled = source.playerControlled
		copies.append(copy)
	if not application_succeeded:
		_rollback_copies(copies, game_context)
		return []
	_strip_duplicate(source, duplicate_keyword, game_context)
	applied_data = {"amount": copies.size(), "copies": copies.duplicate()}
	return copies

func _rollback_copies(copies: Array[CardData], game_context: MatchRuntime) -> void:
	for copy: CardData in copies:
		game_context.unregister_card_abilities(copy)
		if not game_context.game_data.destroy_card(copy):
			push_error("DuplicateEvent: failed to roll back a partially created copy")
			continue
		game_context.presentation.destroy_card(copy)

func _strip_duplicate(card: CardData, duplicate_keyword: String,
		game_context: MatchRuntime = null) -> void:
	card.remove_keyword(duplicate_keyword)
	for ability: TriggeredAbility in card.triggered_abilities.duplicate():
		if ability.effect_type != EffectType.Type.DUPLICATE:
			continue
		if game_context and ability.game_ref and ability.game_ref.get_ref() == game_context:
			ability.unregister_from_game(game_context)
		card.triggered_abilities.erase(ability)

func _controller_hand(card: CardData, game_context: MatchRuntime) -> GameZone.e:
	if card.playerControlled:
		return GameZone.e.HAND_PLAYER
	var lieutenant: LieutenantData = game_context.game_data.get_lieutenant_data_by_role(card.lieutenant_role)
	return lieutenant.hand_zone if lieutenant else GameZone.e.HAND_COMMANDER
