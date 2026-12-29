@abstract
extends RefCounted
class_name MatchPresentation

## Gameplay-facing presentation boundary. Implementations must settle prompts
## on session cancellation and release their UI before returning a response.
@abstract func choose_card(session: InteractionCoordinator.Session, items: Array[CardData], dismissible: bool) -> int
@abstract func select_cards(session: InteractionCoordinator.Session, request: SelectionRequest) -> Variant
@abstract func queue_resolved_event(record: Dictionary) -> void
@abstract func flush_resolved_events() -> void

func choose_x(_session: InteractionCoordinator.Session, _card: CardData, _maximum: int) -> int:
	push_error("MatchPresentation: choosing X requires a presentation policy")
	return -1

func choose_payment(_session: InteractionCoordinator.Session, _options: Array[String]) -> int:
	push_error("MatchPresentation: choosing payment requires a presentation policy")
	return -1

## Scene-free clients default to the rightmost legal column.
func choose_combat_column(_session: InteractionCoordinator.Session, _card: CardData, _zone: GameZone.e, columns: Array[int]) -> int:
	return columns.back()

## Noninteractive presentation operations deliberately do nothing in scene-free
## implementations. Choices above always require an explicit policy.
func create_card(_card: CardData, _zone: GameZone.e) -> void:
	pass

func combatants_changed(_index: int) -> void:
	pass

func destroy_card(_card: CardData) -> void:
	pass

func move_card(_card: CardData, _origin: GameZone.e, _destination: GameZone.e, _index: int) -> void:
	pass

func begin_effect_presentation() -> void:
	pass

func end_effect_presentation(_completed: bool = true) -> void:
	pass

func begin_movement_batch() -> void:
	pass

func finish_movement_batch() -> void:
	pass

func prepare_drawn_card(_card: CardData, _origin: GameZone.e, _destination: GameZone.e) -> void:
	pass

func channel_card(_card: CardData) -> void:
	pass

func prepare_cast(_session: InteractionCoordinator.Session, _card: CardData, _origin: GameZone.e) -> bool:
	return true

## Scene-free clients resolve triggers without a display presentation.
func should_present_triggers() -> bool:
	return false

## Capture before combat removes the lingering display; scene-free clients have no origin.
func capture_combat_lingering_origin(_source: CardData, _location_index: int) -> Variant:
	return null

func capture_trigger_presentation(_source: CardData, _text: Variant, _origin: Variant) -> Dictionary:
	return {}

## Queue notifications are synchronous and must never wait for presentation.
## The identity is one occurrence, or a shared printed-trigger ticket.
func queue_trigger_presentation(_identity: RefCounted, _source: CardData,
		_text: Variant = null, _origin: Variant = null) -> void:
	pass

func reorder_queued_trigger(_identity: RefCounted) -> void:
	pass

func discard_trigger_presentation(_identity: RefCounted) -> void:
	pass

func clear_trigger_presentations() -> void:
	pass

func present_queued_trigger(session: InteractionCoordinator.Session, _identity: RefCounted,
		source: CardData, text: Variant = null, origin: Variant = null) -> bool:
	return await present_trigger(session, source, text, origin)

func finish_queued_trigger(_identity: RefCounted, source: CardData, effect_resolved: bool) -> void:
	finish_trigger_presentation(source, effect_resolved)

## null text means the complete source display, including its keyword text.
func present_trigger(_session: InteractionCoordinator.Session, _source: CardData, _text: Variant = null,
		_origin: Variant = null) -> bool:
	return true

func finish_trigger_presentation(_source: CardData, _effect_resolved: bool = true) -> void:
	pass

func refresh_highlights() -> void:
	pass

func refresh_combat_strength_totals() -> void:
	pass

func combat_location_started(_index: int) -> void:
	pass

func begin_combat() -> void:
	pass

func finish_combat() -> void:
	pass

func record_combat_hit(_attacker: CardData, _target: CardData) -> void:
	pass

func defer_combat_damage(_target: CardData, _amount: int) -> void:
	pass

func exchange_positions(_first: CardData, _second: CardData, _first_index: int, _second_index: int) -> void:
	pass

func location_damage(_index: int, _damage: int, _by_player: bool) -> void:
	pass

func combat_location_damage(index: int, damage: int, by_player: bool, _source: CardData) -> void:
	location_damage(index, damage, by_player)

func reveal_card(_card: CardData) -> void:
	pass

func automates_ability_choices() -> bool:
	return false
