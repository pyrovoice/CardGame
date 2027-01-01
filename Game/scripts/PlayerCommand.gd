extends RefCounted
class_name PlayerCommand

enum Kind { PLAY, CHANNEL, ACTIVATE, DECLARE_ATTACKERS, RESOLVE_COMBAT, END_TURN }
enum Status { QUEUED, EXECUTING, COMPLETED, REJECTED, CANCELLED }

signal settled

var id: int = get_instance_id()
var card: CardData
var extra_deck_slot: ExtraDeckSlot
var source_zone: GameZone.e
var source_revision: int
var destination: GameZone.e
var formation: Dictionary = {}
var formation_result: Dictionary = {}
var kind: Kind
var ability: ActivatedAbility
var status: Status = Status.QUEUED
var reason: String = ""

class ExecutionPermit extends RefCounted:
	var command: PlayerCommand
	var active: bool = true

func finish(outcome: Status, message: String = "") -> void:
	if status not in [Status.QUEUED, Status.EXECUTING]:
		return
	status = outcome
	reason = message
	settled.emit()
