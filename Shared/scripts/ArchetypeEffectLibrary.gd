extends Object
class_name ArchetypeEffectLibrary

## Registry of archetype passive abilities.
## Each archetype defines one or more LingeringEffect objects that are
## registered as persistent, invisible lingering effects at game start.
##
## Adding a new archetype:
##   1. Add an entry to _REGISTRY below.
##   2. Write a static func _create_<archetype>_abilities() -> Array[LingeringEffect].
##
## The archetype ID is the lowercase name from the deck JSON ("name" field lowercased).

static func create_and_register(archetype_id: String, game: MatchRuntime) -> void:
	if archetype_id.is_empty():
		return

	var abilities: Array[LingeringEffect] = _build(archetype_id)
	for ability: LingeringEffect in abilities:
		game.lingering_controller.register(ability)

# ---------------------------------------------------------------------------
# Internal dispatch
# ---------------------------------------------------------------------------

static func _build(archetype_id: String) -> Array[LingeringEffect]:
	match archetype_id:
		"punglynd":
			return _create_punglynd_abilities()
		_:
			push_warning("ArchetypeEffectLibrary: no abilities defined for archetype '%s'" % archetype_id)
			return []

# ---------------------------------------------------------------------------
# Punglynd – "Dark Whisper"
# After the opponent's main phase, add Corrupted to a random opposing creature.
# ---------------------------------------------------------------------------

static func _create_punglynd_abilities() -> Array[LingeringEffect]:
	# Phantom source card that acts as the ability's owner for the whole game.
	var source: CardData = CardData.new()
	source.cardName = "Punglynd Archetype Power"

	var ability: LingeringEffect = LingeringEffect.new(
		source,
		TriggeredAbility.GameEventType.OPPONENT_TURN_END,
		EffectType.Type.ADD_KEYWORD
	)
	ability.one_shot = false
	ability.exhausts_on_use = true
	ability.refreshes_on_turn_start = true
	ability.effect_parameters = {
		"KW":          "Corrupted",
		"Duration":    "Permanent",
		"ValidCards":  "Creature.Opponent",
		"NumCard":     1,
		"Choice":      "Random",
	}

	var result: Array[LingeringEffect] = [ability]
	return result
