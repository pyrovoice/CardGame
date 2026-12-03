extends ReplacementEffect

var protected_card: WeakRef
var game_ref: WeakRef

func _init(source: CardData, target: CardData, game: MatchRuntime) -> void:
	super(source, {"EventType": EffectType.Type.DEAL_DAMAGE, "ActiveZones": "Battlefield"}, {})
	protected_card = weakref(target)
	game_ref = weakref(game)
	game.end_of_turn_cleanup.connect(expire)

func applies_to_specific(context: Dictionary, game: MatchRuntime) -> bool:
	var target: CardData = protected_card.get_ref()
	return target != null and target != source_card_data and GameZone.is_in_play(game.game_data.get_card_zone(target)) and context.get("Targets", []) == [target]

func apply_modification(context: Dictionary, _game: MatchRuntime) -> Dictionary:
	var modified: Dictionary = context.duplicate()
	modified["Targets"] = [source_card_data]
	return modified

func expire() -> void:
	var game: MatchRuntime = game_ref.get_ref()
	if game and game.end_of_turn_cleanup.is_connected(expire):
		game.end_of_turn_cleanup.disconnect(expire)
	if game:
		game.replacements.unregister_replacement_effect(self)
