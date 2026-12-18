extends Effect
class_name RecycleEffect

## Exile Num cards at random from the controller's graveyard.
## Optionally prompts the player when Mandatory is false ("You may Recycle N").
## Remembers the exiled cards so sub-abilities can reference them via Affected$ Card.Remembered.
## Sub-ability (SubAbility$) fires only on success — use it for the "If you do" effect.
##
## Parameters:
##   Num (int, default 1)               — cards to exile from graveyard
##   Mandatory (bool, default true)     — false = player can decline
##   subAbility_effect_type (String)    — follow-up effect type (embedded by CardLoader)
##   subAbility_parameters (Dictionary) — follow-up effect parameters

func can_execute(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> bool:
	# Base class handles pre-selected targets, conditions, parsing, and ValidTargets checks
	if not super.can_execute(parameters, source_card_data, game_context):
		return false
	
	print("🔍 [RECYCLE CAN_EXECUTE] mandatory=", mandatory, ", num_cards=", num_cards)
	
	var graveyard_zone = GameZone.e.GRAVEYARD_PLAYER if event_owner != GameEventScript.Owner.OPPONENT else GameZone.e.GRAVEYARD_OPPONENT
	var graveyard_size = game_context.game_data.get_cards_for_effect(
		graveyard_zone, source_card_data, parameters.get("GeneralControllerIsPlayer")).size()
	var result = graveyard_size >= num_cards
	print("🔍 [RECYCLE CAN_EXECUTE] graveyard_size=", graveyard_size, ", num_cards=", num_cards, ", result=", result)
	return result

func declare_selections(parameters: Dictionary, _source_card_data: CardData, _game_context: MatchRuntime) -> Array:
	# mandatory and num_cards are already parsed by _parse_parameters()
	if mandatory:
		return []  # can_execute() already guards the precondition; no player choice needed
	# Binary "You may" prompt — empty pool, custom confirm label, Cancel = skip.
	return [
		SelectionRequest.new()
			.optional()
			.with_confirm_text("Recycle " + str(num_cards))
			.with_result_key("RecycleChoice")
	]

func create_events(parameters: Dictionary, source_card_data: CardData, game_context: MatchRuntime) -> Array[GameEventScript]:
	# mandatory and num_cards are already parsed by _parse_parameters()
	var graveyard_zone = GameZone.e.GRAVEYARD_PLAYER if event_owner != GameEventScript.Owner.OPPONENT else GameZone.e.GRAVEYARD_OPPONENT

	var graveyard_cards = game_context.game_data.get_cards_for_effect(
		graveyard_zone, source_card_data, parameters.get("GeneralControllerIsPlayer"))

	if graveyard_cards.size() < num_cards:
		print("⚠️ [RECYCLE] Not enough cards in graveyard (need ", num_cards, ", have ", graveyard_cards.size(), ")")
		return []

	if not mandatory:
		# run() injected the player's answer: null = Cancel/skip, [] = Confirm/proceed
		if parameters.get("RecycleChoice") == null:
			print("♻️ [RECYCLE] Player skipped Recycle ", num_cards)
			return []  # Empty return — sub-ability will not fire

	# Re-fetch after prompt in case graveyard changed
	graveyard_cards = game_context.game_data.get_cards_for_effect(
		graveyard_zone, source_card_data, parameters.get("GeneralControllerIsPlayer"))
	if graveyard_cards.size() < num_cards:
		print("⚠️ [RECYCLE] Graveyard no longer has enough cards after prompt")
		return []

	var cards_copy: Array[CardData] = graveyard_cards.duplicate()
	cards_copy.shuffle()
	var to_exile = cards_copy.slice(0, num_cards)

	var events: Array[GameEventScript] = []
	for card: CardData in to_exile:
		events.append(make_recycle_event(card, graveyard_zone, parameters, source_card_data, game_context))
	return events

static func make_recycle_event(card: CardData, graveyard_zone: GameZone.e, parameters: Dictionary,
		source: CardData, game: MatchRuntime) -> GameEventScript:
	var event_params: Dictionary = parameters.duplicate()
	var origin: GameZone.e = game.game_data.get_card_zone(card)
	event_params["Targets"] = [card]
	event_params["OriginZone"] = origin
	event_params["RecycleFromZone"] = graveyard_zone
	event_params["Cause"] = "Recycle"
	event_params["dying_card"] = card
	event_params["from_zone"] = origin
	return GameEventScript.new(EffectType.Type.RECYCLE_CARD, event_params, source)

func validate_parameters(_parameters: Dictionary) -> bool:
	return true

func get_description(parameters: Dictionary) -> String:
	var num = parameters.get("Num", 1)
	var mandatory = parameters.get("Mandatory", true)
	if mandatory:
		return "Recycle " + str(num)
	return "You may Recycle " + str(num)
