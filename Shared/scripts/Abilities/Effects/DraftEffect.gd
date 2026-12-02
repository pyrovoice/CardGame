extends Effect
class_name DraftEffect

## Effect that lets the player draft a card from an archetype pool to hand.
## Parameters:
##   Archetype$           — pool to draft from (e.g. "Punglynd")
##   Mandatory$           — false = show Skip button (default: true)
##   AlternativeResolve$  — SVar to run when pool is empty (can_execute=false)
##                          Also executed by the sequencer when the player skips (Mandatory$ false)
##   SubAbility$          — SVar to run after a successful draft (the drafted card is remembered)

func can_execute(parameters: Dictionary, source_card_data: CardData, game_context: Game) -> bool:
	# Base class handles pre-selected targets, conditions, and ValidTargets checks
	if not super.can_execute(parameters, source_card_data, game_context):
		return false
	
	# Draft-specific check: pool must not be empty
	return not _get_draft_pool(parameters).is_empty()

func create_events(parameters: Dictionary, source_card_data: CardData, game_context: Game) -> Array[GameEventScript]:
	# mandatory, archetype, and alternative_resolve are already parsed by _parse_parameters()
	var pool = _get_draft_pool(parameters)

	# Pick up to 3 unique cards at random for the draft window
	pool.shuffle()
	var choices: Array[CardData] = []
	choices.assign(pool.slice(0, min(3, pool.size())))
	var picker: CardChoicePicker = game_context.game_view.card_choice_picker

	if not mandatory:
		game_context.game_view.push_action_buttons(
			{"text": "Skip", "callback": func(): picker.skip()},
			null,  # hide secondary during draft
			picker  # auto-pops when picker hides
		)

	picker.show_choices(choices, not mandatory)

	var chosen_index: int = await picker.choice_made

	if chosen_index == -1:
		_event_creation_declined = true
		return []  # Skipped — sub-ability will not fire

	var event_params: Dictionary = parameters.duplicate()
	event_params["CardPool"] = [choices[chosen_index]]
	event_params["NumCard"] = 1
	event_params["DestinationZone"] = GameZone.e.HAND_PLAYER if event_owner != GameEventScript.Owner.OPPONENT else GameZone.e.HAND_COMMANDER
	event_params["OwnerHand"] = true
	event_params["OwnerDestinationZone"] = event_params["DestinationZone"]
	return [GameEventScript.new(EffectType.Type.DRAFT, event_params, source_card_data)]

func validate_parameters(parameters: Dictionary) -> bool:
	return parameters.has("Archetype")

func get_description(parameters: Dictionary) -> String:
	return "Draft a " + parameters.get("Archetype", "card") + " to hand"

# Returns the filtered pool: archetype cards, no legendaries
func _get_draft_pool(parameters: Dictionary) -> Array[CardData]:
	var archetype_str: String = parameters.get("Archetype", "")
	var archetype_key = archetype_str.to_upper()

	var archetype: int = CardLoader.Archetype.UNKNOWN
	if archetype_key in CardLoader.Archetype:
		archetype = CardLoader.Archetype[archetype_key]

	if archetype == CardLoader.Archetype.UNKNOWN:
		push_error("DraftEffect: unknown Archetype$ '" + archetype_str + "'")
		return []

	var pool: Array[CardData] = []
	for card in CardLoaderAL.get_archetype_pool(archetype):
		if not card.hasType(CardData.CardType.LEGENDARY):
			pool.append(card)
	return pool
