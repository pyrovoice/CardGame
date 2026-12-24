extends Node
class_name AbilityManager

## Legacy autoload ingress. Rules use runtime.abilities.
var _abilities := MatchAbilities.new()

func activateAbility(source_card_data: CardData, activated_ability: ActivatedAbility, host: Object, pre_selections: MatchSelections.CardPlaySelections = null) -> bool:
	var game_context: MatchRuntime = MatchContext.from_host(host)
	return await game_context.abilities.activateAbility(source_card_data, activated_ability, game_context, pre_selections)

func _run_activation(session: InteractionCoordinator.Session, source_card_data: CardData, activated_ability: ActivatedAbility, host: Object, pre_selections: MatchSelections.CardPlaySelections) -> bool:
	var game_context: MatchRuntime = MatchContext.from_host(host)
	return await game_context.abilities._run_activation(session, source_card_data, activated_ability, game_context, pre_selections)

func executeAbilityEffect(source_card_data: CardData, ability, host: Object, event_context: Dictionary = {}):
	var game_context: MatchRuntime = MatchContext.from_host(host)
	return await game_context.abilities.executeAbilityEffect(source_card_data, ability, game_context, event_context)

func evaluateCondition(condition: String, triggeringCard_data: CardData, game: MatchRuntime,
		compare_card_data: CardData, source_zones: Array) -> bool:
	return _abilities.evaluateCondition(condition, triggeringCard_data, game, compare_card_data, source_zones)

func _resolve_condition_value(ref: String, self_card: CardData, target_card: CardData,
		source_view: SourceCardView, game: MatchRuntime) -> Variant:
	return _abilities._resolve_condition_value(ref, self_card, target_card, source_view, game)

func _is_alone_at_location(card_data: CardData, game: MatchRuntime,
		source_view: SourceCardView) -> bool:
	return _abilities._is_alone_at_location(card_data, game, source_view)

static func place_token_at_location(token_card: Card, location: Node3D):
	"""Place the token card at the specified location"""
	
	# Add to scene tree first so _ready() gets called
	var card_parent: Node3D = (location as GridContainer3D).card_views if location is GridContainer3D else location
	card_parent.add_child(token_card)
	
	# Use call_deferred to set rotation after _ready() completes
	token_card.call_deferred("_set_token_rotation")
	
	if location.has_method("getNextEmptyLocation"):
		# Place in a container that provides empty positions.
		var target_pos = location.getNextEmptyLocation()
		if target_pos != Vector3.INF:
			# Use position relative to parent
			token_card.position = target_pos + Vector3(0, 0.1, 0)
		else:
			print("❌ No empty location available for token")
	else:
		# Generic placement
		token_card.position = Vector3.ZERO
	
	# Call updateDisplay after the card is in the scene tree and positioned
	if token_card.has_method("updateDisplay"):
		token_card.updateDisplay()
	
	# Set objectID if not set
	if not token_card.objectID:
		token_card.objectID = token_card.cardData.cardName + "_token_" + str(Time.get_unix_time_from_system())

## Spell Effect Execution
## Handles spell casting and effect resolution
