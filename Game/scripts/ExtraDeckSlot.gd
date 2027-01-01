extends RefCounted
class_name ExtraDeckSlot

signal changed

var template: CardData
var player_owned: bool
var casting: bool = false:
	set(value):
		if casting != value:
			casting = value
			changed.emit()
var refresh_remaining: int = 0:
	set(value):
		if refresh_remaining != value:
			refresh_remaining = value
			changed.emit()

func _init(card_template: CardData, owned: bool = true) -> void:
	template = card_template
	player_owned = owned
