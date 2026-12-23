extends SceneTree

const RESULT_PREFIX := "CARDGAME_TEST_RESULT:"
const TEST_START_PREFIX := "CARDGAME_TEST_START:"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or args[0] not in ["controller", "view", "graphical"]:
		push_error("Expected the controller, view or graphical suite and test names or --list")
		quit(2)
		return

	if args[0] == "graphical" and (DisplayServer.get_name() == "headless"
			or RenderingServer.get_video_adapter_name().is_empty()):
		push_error("Graphical suite requires a real display and renderer; it cannot run headlessly")
		quit(2)
		return

	# Load the scene after autoloads are initialized.
	var runner: Node = load("res://Test/TestGameRunner.tscn").instantiate()
	runner.populate_test_menu = false
	root.add_child(runner)
	if args[0] == "controller":
		runner._on_controller_selected()
	elif args[0] == "view":
		runner._on_view_selected()
	else:
		runner._on_graphical_selected()
	var manager = runner.current_test_manager
	var test_methods: Array[String] = manager._discover_test_methods()

	if args.size() == 2 and args[1] == "--list":
		print(RESULT_PREFIX + JSON.stringify({"suite": args[0], "tests": test_methods}))
	else:
		for test_name: String in args.slice(1):
			if test_name not in test_methods:
				push_error("Unknown test: " + test_name)
				manager.free()
				runner.queue_free()
				quit(2)
				return
		var results: Array[Dictionary] = []
		for index: int in range(1, args.size()):
			if index > 1:
				manager.free()
				if args[0] == "controller":
					runner._on_controller_selected()
				elif args[0] == "view":
					runner._on_view_selected()
				else:
					runner._on_graphical_selected()
				manager = runner.current_test_manager
			print(TEST_START_PREFIX + args[index])
			results.append(await manager._run_single_test(args[index], manager.is_headless_mode()))
			await runner.cleanup_game()
		if results.size() == 1:
			print(RESULT_PREFIX + JSON.stringify({"suite": args[0], "result": results[0]}))
		else:
			print(RESULT_PREFIX + JSON.stringify({"suite": args[0], "results": results}))

	manager.free()
	runner.queue_free()
	await process_frame
	quit()
