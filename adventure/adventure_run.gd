extends Node

var state: AdventureRunState

func start_run() -> void:
	state = AdventureRunState.new(true)

func clear_run() -> void:
	state = null
