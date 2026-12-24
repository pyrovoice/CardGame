extends Control

const GAME_SCENE: String = "res://Game/scenes/game_controller.tscn"
const MENU_SCENE: String = "res://MainMenu/scenes/MainMenu.tscn"

# Optional navigation adapter with the same Error contract as SceneTree.
var scene_transition: Callable
var _menu_exit_complete: bool = false

@onready var status: Label = $Layout/Status
@onready var message: Label = $Layout/Message
@onready var offer_container: HBoxContainer = $Layout/Offer
@onready var boss_button: Button = $Layout/Boss
@onready var menu_button: Button = $Layout/Menu

func _ready() -> void:
	if not AdventureRunAL.state:
		push_error("Adventure: no active run")
		message.text = "No active run. Return to the main menu."
		boss_button.hide()
		menu_button.show()
		menu_button.pressed.connect(_return_to_menu)
		return
	AdventureRunAL.state.changed.connect(_refresh)
	boss_button.pressed.connect(_challenge_boss)
	menu_button.pressed.connect(_return_to_menu)
	_refresh()

func _refresh() -> void:
	var run: AdventureRunState = AdventureRunAL.state
	status.text = "Soulfire: %d    Exploration: %d    Boss meter: %d / 10    Bosses: %d / 6" % [
		run.soulfire, run.exploration_points, run.boss_meter, run.bosses_won]
	for child in offer_container.get_children():
		offer_container.remove_child(child)
		child.queue_free()
	if run.phase == AdventureRunState.Phase.WON or run.phase == AdventureRunState.Phase.LOST:
		message.text = "Run victory!" if run.phase == AdventureRunState.Phase.WON else "Run defeated."
		boss_button.hide()
		menu_button.show()
		return
	menu_button.hide()
	boss_button.visible = run.phase == AdventureRunState.Phase.EXPLORING
	boss_button.text = "Challenge mid boss" if run.bosses_won % 2 == 0 else "Challenge ultimate boss"
	message.text = "Hold a card to enter. Drag a non-fight card to the right to destroy it (+1 EP)."
	if run.is_boss_pending():
		message.text = "Boss fight required. EP-spending services are unavailable. " + message.text
	for index in range(run.offer.size()):
		var kind: AdventureRunState.EventKind = run.offer[index]
		var card := AdventureEventCard.new()
		card.slot = index
		card.fight = kind == AdventureRunState.EventKind.FIGHT
		card.custom_minimum_size = Vector2(220, 280)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.text = _event_label(kind, run)
		card.enter_requested.connect(_enter_event)
		card.destroy_requested.connect(_destroy_event)
		offer_container.add_child(card)

func _event_label(kind: AdventureRunState.EventKind, run: AdventureRunState) -> String:
	match kind:
		AdventureRunState.EventKind.FIGHT:
			if run.is_boss_pending():
				return "MID BOSS\nNecromancer (placeholder)" if run.bosses_won % 2 == 0 else "ULTIMATE BOSS\nNecromancer (placeholder)"
			return "FIGHT\nNecromancer (placeholder)"
		AdventureRunState.EventKind.SHOP:
			return "SHOP\nServices coming later"
		AdventureRunState.EventKind.REMOVAL:
			return "CARD REMOVAL\nServices coming later"
		AdventureRunState.EventKind.IMPROVEMENT:
			return "CARD IMPROVEMENT\nServices coming later"
		AdventureRunState.EventKind.HEALING:
			return "HEALING\nServices coming later"
	return "Unknown event"

func _enter_event(slot: int) -> void:
	var run: AdventureRunState = AdventureRunAL.state
	if slot < 0 or slot >= run.offer.size():
		push_warning("Adventure: invalid event selection")
		return
	if run.offer[slot] != AdventureRunState.EventKind.FIGHT:
		message.text = "This service is not available yet. You can destroy the event for 1 EP."
		return
	if run.begin_fight(slot):
		_open_combat(run)

func _challenge_boss() -> void:
	var run: AdventureRunState = AdventureRunAL.state
	if run.challenge_boss():
		_open_combat(run)

func _open_combat(run: AdventureRunState) -> void:
	var result: Error = _change_scene(GAME_SCENE)
	if result != OK:
		push_error("Adventure: unable to open combat: %s" % error_string(result))
		run.cancel_fight()
		message.text = "Could not open combat. Try the fight again."

func _destroy_event(slot: int) -> void:
	AdventureRunAL.state.destroy_event(slot)

func _return_to_menu() -> void:
	var run: AdventureRunState = AdventureRunAL.state
	# This is an exit for completed runs, not an active-run abandon action.
	if _menu_exit_complete or (run and run.phase != AdventureRunState.Phase.WON \
			and run.phase != AdventureRunState.Phase.LOST):
		return
	var result: Error = _change_scene(MENU_SCENE)
	if result != OK:
		push_error("Adventure: unable to open main menu: %s" % error_string(result))
		message.text = "Could not open the main menu. Your run is kept. Try returning again."
		menu_button.text = "Retry return to main menu"
		return
	_menu_exit_complete = true
	menu_button.disabled = true
	if AdventureRunAL.state == run:
		AdventureRunAL.clear_run()

func _change_scene(destination: String) -> Error:
	if scene_transition.is_valid():
		return scene_transition.call(destination)
	return get_tree().change_scene_to_file(destination)
