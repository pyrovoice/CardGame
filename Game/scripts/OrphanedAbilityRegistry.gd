extends RefCounted
class_name OrphanedAbilityRegistry

var _game_ref: WeakRef
var _game: MatchRuntime:
	get:
		return _game_ref.get_ref() as MatchRuntime

var abilities: Array[TriggeredAbility] = []

func _init(game: MatchRuntime) -> void:
	_game_ref = weakref(game)

func register(ability: TriggeredAbility) -> void:
	abilities.append(ability)
	ability.register_to_game(_game)
	var owner: CardData = ability.get_owner()
	var owner_name: String = owner.cardName if owner else "Unknown"
	print("🔗 [ORPHANED ABILITY] Registered: ", ability.get_description(), " (from ", owner_name, ")")

func unregister(ability: TriggeredAbility) -> void:
	if ability in abilities:
		ability.unregister_from_game(_game)
		abilities.erase(ability)
		var owner: CardData = ability.get_owner()
		if owner and ability.owns_lingering_display and owner.last_battlefield_location >= 0:
			var location: CombatLocationData = _game.data.get_combat_location(owner.last_battlefield_location)
			if location:
				location.remove_lingering(owner)
		var owner_name: String = owner.cardName if owner else "Unknown"
		print("🗑️ [ORPHANED ABILITY] Unregistered: ", ability.get_description(), " (from ", owner_name, ")")

func cleanup_end_of_turn() -> void:
	var to_remove: Array[TriggeredAbility] = []
	for ability: TriggeredAbility in abilities:
		if ability.cleanup_at_end_of_turn:
			to_remove.append(ability)
	for ability: TriggeredAbility in to_remove:
		unregister(ability)
	if not to_remove.is_empty():
		print("🗑️ [ORPHANED ABILITY] Cleaned up ", to_remove.size(), " end-of-turn abilities")

func clear() -> void:
	for ability: TriggeredAbility in abilities.duplicate():
		unregister(ability)
