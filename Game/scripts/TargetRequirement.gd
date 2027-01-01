extends RefCounted
class_name TargetRequirement

enum Policy { PROMPT, FIRST, RANDOM }

var role: String
var description: String
var parameters: Dictionary
var caster_relative: bool = false
var battlefield_only: bool = false
var optional: bool = false
var casting: bool = false
var binding_key: String = "Targets"
var single_binding: bool = false
var _zone: String = ""
var _filter: CardFilter.Compiled

func _init(p_role: String, filter: String, p_parameters: Dictionary = {}) -> void:
	role = p_role
	description = filter
	parameters = p_parameters.duplicate(true)
	optional = bool(parameters.get("Optional", false)) or not bool(parameters.get("Mandatory", true))
	var remaining: String = filter
	for zone: String in ["Graveyard.Player", "Graveyard.Opponent", "Hand.Player",
			"Hand.Opponent", "Deck.Player", "Deck.Opponent", "Battlefield.Player"]:
		if filter.begins_with(zone):
			_zone = zone
			remaining = filter.substr(zone.length()).trim_prefix("+")
			break
	_filter = CardFilter.compile(remaining)

func is_valid() -> bool:
	return _filter != null

func pool(source: CardData, game: MatchRuntime, context: Dictionary = {}) -> Array[CardData]:
	if not is_valid():
		return []
	var zones: Array = []
	var zone_value: Variant = context.get(CardAbility.SOURCE_ZONES,
		[game.game_data.get_card_zone(source)] if source else [])
	if not zone_value is Array:
		push_error("TargetRequirement: invalid source zones")
		return []
	zones.assign(zone_value)
	var evaluation: Dictionary = {}
	if caster_relative:
		if not source:
			push_error("TargetRequirement: caster-relative filters require a source")
			return []
		var view: SourceCardView = SourceCardView.resolve(source, game, zones)
		if not view:
			push_warning("TargetRequirement: source unavailable for target filtering")
			return []
		evaluation["controller_is_player"] = view.player_controlled
	var candidates: Array[CardData] = game.game_data.get_cards_in_play()
	if not _zone.is_empty():
		var zone: GameZone.e = game.game_data.parse_zone_string_to_enum(_zone, true)
		candidates = game.game_data.get_cards_for_effect(zone, source, null, zones)
	if battlefield_only:
		candidates = candidates.filter(func(card: CardData) -> bool:
			return GameZone.is_in_play(game.game_data.get_card_zone(card)))
	return _filter.select(candidates, source, null, evaluation)

func make_request(source: CardData, game: MatchRuntime, context: Dictionary = {},
		report_errors: bool = true) -> SelectionRequest:
	var candidates: Array[CardData] = pool(source, game, context)
	var values: Dictionary = parameters.duplicate(true)
	for key: String in context:
		if single_binding and key in ["NumCard", "ChoiceMode", "ChoiceMin", "ChoiceMax"]:
			continue
		values[key] = context[key]
	if not values.has(CardAbility.SOURCE_ZONES):
		values[CardAbility.SOURCE_ZONES] = [game.game_data.get_card_zone(source)]
	if not values.has("eventOwner"):
		values["eventOwner"] = Effect.GameEventScript.Owner.PLAYER \
			if source.playerControlled else Effect.GameEventScript.Owner.OPPONENT
	var constraints: Dictionary = Effect.target_choice_constraints(values, source, game, candidates.size(), report_errors)
	if constraints.is_empty():
		return null
	var request: SelectionRequest = SelectionRequest.new().with_pool(candidates) \
		.with_count(constraints["max"]).with_min_count(constraints["min"]).with_max_count(constraints["max"]) \
		.with_description(description).with_context(role).with_source_card(source)
	request.with_display_counts(constraints["min"], constraints["display_max"])
	request.result_parameters = constraints["parameters"]
	if casting:
		request.with_casting_card(source)
	if optional:
		request.optional()
	return request

func select_targets(request: SelectionRequest, game: MatchRuntime, policy: Policy) -> MatchSelections.SelectionResult:
	if request == null:
		return MatchSelections.SelectionResult.new(OperationResult.Status.FAILED)
	if request.effective_min() > request.pool.size():
		if request.is_optional and policy != Policy.PROMPT:
			return validate(request, [])
		if not request.is_optional:
			print("Not enough valid targets for ", request.context)
			return MatchSelections.SelectionResult.new(OperationResult.Status.FAILED)
	var selected: Array[CardData] = []
	if request.effective_max() > 0 and not request.pool.is_empty():
		if policy == Policy.PROMPT:
			var answer: Variant = await game.select_cards(request)
			if answer == null:
				return MatchSelections.SelectionResult.new(OperationResult.Status.DECLINED)
			if not answer is Array:
				push_error("TargetRequirement: invalid selection response")
				return MatchSelections.SelectionResult.new(OperationResult.Status.FAILED)
			selected.assign(answer)
		else:
			var candidates: Array[CardData] = request.pool.duplicate()
			if policy == Policy.RANDOM:
				candidates.shuffle()
			selected.assign(candidates.slice(0, request.effective_max()))
	return validate(request, selected)

func validate(request: SelectionRequest, selected: Array[CardData]) -> MatchSelections.SelectionResult:
	if not accepts(request, selected):
		print("Invalid selection for ", role)
		return MatchSelections.SelectionResult.new(OperationResult.Status.FAILED)
	return MatchSelections.SelectionResult.new(OperationResult.Status.COMPLETED, selected)

func accepts(request: SelectionRequest, selected: Array[CardData]) -> bool:
	return request != null and request.accepts(selected)

func from_bindings(bindings: Dictionary) -> Array[CardData]:
	var result: Array[CardData] = []
	var value: Variant = bindings.get(binding_key)
	if value is Array:
		result.assign(value)
	elif value is CardData:
		result.append(value)
	return result

func bind(context: Dictionary, selected: Array[CardData]) -> void:
	context[binding_key] = (selected[0] if not selected.is_empty() else null) \
		if single_binding else selected
