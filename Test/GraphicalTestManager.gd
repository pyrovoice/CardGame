extends BaseTestManager

## This suite requires a real rendering server, including when invoked from the UI.
static func renderer_available() -> bool:
	return DisplayServer.get_name() != "headless" \
		and not RenderingServer.get_video_adapter_name().is_empty()

func is_headless_mode() -> bool:
	return false

func _run_single_test(test_method: String, headless: bool = false) -> Dictionary:
	if not renderer_available():
		var now: int = Time.get_ticks_msec()
		return {"test": test_method, "passed": false,
			"error": "Graphical suite requires a real display and renderer",
			"start_time": now, "end_time": now, "duration_ms": 0}
	return await super._run_single_test(test_method, headless)

func runTests() -> Dictionary:
	test_results.clear()
	var passed: int = 0
	var failed: int = 0
	for method: String in _discover_test_methods():
		var result: Dictionary = await _run_single_test(method, false)
		test_results.append(result)
		session_test_results[method] = result
		if result.passed:
			passed += 1
			print("✅ PASSED: ", method, " (", result.duration_ms, "ms)")
		else:
			failed += 1
			print("❌ FAILED: ", method, " - ", result.error)
	print("Graphical results: ", passed, " passed, ", failed, " failed")
	return {"passed": passed, "failed": failed, "results": test_results}

func _render_image(viewport: SubViewport) -> Image:
	# Allow both the card's 2D subviewports and this 3D viewport to finish.
	for i: int in range(3):
		await test_runner.get_tree().process_frame
		await RenderingServer.frame_post_draw
	return viewport.get_texture().get_image()

func _badge_screen_rect(camera: Camera3D, badge: MeshInstance3D, size: Vector2i) -> Rect2i:
	var half: Vector2 = (badge.mesh as PlaneMesh).size / 2.0
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for x: float in [-half.x, half.x]:
		for z: float in [-half.y, half.y]:
			var point: Vector3 = badge.to_global(Vector3(x, 0.0, z))
			if camera.is_position_behind(point):
				return Rect2i()
			var screen: Vector2 = camera.unproject_position(point)
			minimum = minimum.min(screen)
			maximum = maximum.max(screen)
	var rect := Rect2i(Vector2i(floori(minimum.x), floori(minimum.y)),
		Vector2i(ceili(maximum.x) - floori(minimum.x), ceili(maximum.y) - floori(minimum.y)))
	return rect.intersection(Rect2i(Vector2i.ZERO, size))

func _changed_pixels(a: Image, b: Image, rect: Rect2i) -> int:
	var changed: int = 0
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var first: Color = a.get_pixel(x, y)
			var second: Color = b.get_pixel(x, y)
			if absf(first.r - second.r) + absf(first.g - second.g) + absf(first.b - second.b) > 0.12:
				changed += 1
	return changed

func test_location_background_fade_rendered_pixels() -> bool:
	# Render the production zone in its own world, using unlit solid fixtures to
	# isolate alpha composition from lighting, card views, and the game camera.
	var viewport := SubViewport.new()
	viewport.size = Vector2i(256, 128)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	game.add_child(viewport)
	var zone: CombatZone = preload("res://Game/scenes/combat_zone.tscn").instantiate()
	viewport.add_child(zone)
	const FLOOR_MASK: int = 1 << 19
	zone.floor_mesh.layers = FLOOR_MASK
	zone._floor_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.0
	camera.cull_mask = FLOOR_MASK
	camera.position = Vector3(0, 5, 0)
	camera.look_at(Vector3.ZERO, Vector3.FORWARD)
	camera.current = true
	var red_image: Image = Image.create(2, 2, false, Image.FORMAT_RGBA8)
	red_image.fill(Color.RED)
	var green_image: Image = Image.create(2, 2, false, Image.FORMAT_RGBA8)
	green_image.fill(Color.GREEN)
	var blue_image: Image = Image.create(2, 2, false, Image.FORMAT_RGBA8)
	blue_image.fill(Color.BLUE)
	var card := CardData.new()
	card.cardArt = ImageTexture.create_from_image(red_image)
	zone._set_background_card(card)
	var fade: Tween = zone._background_fade
	if not assert_test_not_null(fade, "The pixel fixture must start a background fade"):
		return false
	fade.pause()
	fade.custom_step(0.351)
	card.cardArt = ImageTexture.create_from_image(green_image)
	fade = zone._background_fade
	if not assert_test_true(fade != null and zone._background_layers.size() == 2,
			"Replacing the red background must start a green fade"):
		return false
	fade.pause()
	for layer: MeshInstance3D in zone._background_layers:
		layer.layers = FLOOR_MASK
	var start_image: Image = await _render_image(viewport)
	fade.custom_step(0.175)
	if not assert_test_true(is_equal_approx(
			(zone._background_layers[1].material_override as BaseMaterial3D).albedo_color.a, 0.5),
			"The rendered midpoint must use the deterministically stepped half-opacity material"):
		return false
	var middle_image: Image = await _render_image(viewport)
	card.cardArt = ImageTexture.create_from_image(blue_image)
	fade = zone._background_fade
	fade.pause()
	zone._background_layers[2].layers = FLOOR_MASK
	var interrupted_image: Image = await _render_image(viewport)
	fade.custom_step(0.351)
	var end_image: Image = await _render_image(viewport)
	if not assert_test_true(start_image != null and middle_image != null and interrupted_image != null
			and end_image != null and not start_image.is_empty() and not middle_image.is_empty()
			and not interrupted_image.is_empty() and not end_image.is_empty(),
			"The renderer must return all fade frames"):
		return false
	var start: Color = start_image.get_pixel(128, 64)
	var middle: Color = middle_image.get_pixel(128, 64)
	var interrupted: Color = interrupted_image.get_pixel(128, 64)
	var end: Color = end_image.get_pixel(128, 64)
	print("Location fade pixels: start=", start, " middle=", middle,
			" interrupted=", interrupted, " end=", end)
	if not assert_test_true(start.r > 0.8 and start.g < 0.1 and end.b > 0.8 and end.r < 0.1,
			"The visible center must change from the old red floor to the new blue floor"):
		return false
	if not assert_test_true(absf(middle.r - interrupted.r) < 0.05
			and absf(middle.g - interrupted.g) < 0.05 and absf(middle.b - interrupted.b) < 0.05,
			"Interrupting a fade must preserve the rendered composite"):
		return false
	return assert_test_true(middle.r > 0.1 and middle.g > 0.1
			and middle.r < start.r - 0.1 and middle.g < 0.9,
			"The halfway rendered pixel must contain both old and new artwork")

func test_crumbling_skeleton_overview_badge_pixels() -> bool:
	var template: CardData = get_test_card_template("Crumbling Skeleton")
	var data: CardData = game.createCardData(template, GameZone.camp_zone_for(1, false), false)
	data.is_facedown = false
	await test_runner.get_tree().create_timer(0.7).timeout
	var zone: CombatZone = game.game_view.combat_zones[1]
	var card: Card = game.game_view.get_card_view(data)
	if not assert_test_not_null(card, "Crumbling Skeleton must have a view"):
		return false
	card.updateDisplay()
	if not assert_test_true(zone.is_compact and card.stats_badge.visible
			and card.power_value.text == "1" and card.life_value.text == "1",
			"Skeleton fixture must show its 1 / 1 badge in overview"):
		return false

	# Share the actual game world and copy the overview camera, but exclude the
	# test runner's UI. The test-owned viewport is destroyed with the game.
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_3d = game.game_view.get_world_3d()
	game.add_child(viewport)
	var source_camera: Camera3D = game.player_control.camera
	var camera: Camera3D = source_camera.duplicate(0) as Camera3D
	viewport.add_child(camera)
	camera.global_transform = source_camera.global_transform
	camera.current = true
	var rect: Rect2i = _badge_screen_rect(camera, card.stats_badge, viewport.size)
	if not assert_test_true(rect.size.x >= 4 and rect.size.y >= 3,
			"Badge must project into the overview render target with measurable pixels"):
		return false
	var badge_material: ShaderMaterial = card.stats_badge.get_surface_override_material(0) as ShaderMaterial
	var card_material: ShaderMaterial = card.card_representation.get_surface_override_material(0) as ShaderMaterial
	if not assert_test_true(badge_material != null and badge_material.shader == Card.STATS_BADGE_SHADER
			and card_material != null and card_material.shader == Card.SURFACE_SHADER,
			"Use the production card and opaque badge shaders"):
		return false

	# Deliberately give the transparent card the later sorting priority. Opaque
	# badge pixels must still win their depth test; old transparent badges may
	# be obscured. Both materials otherwise use the real card/viewports.
	card_material.render_priority = 127
	badge_material.render_priority = -127
	card.stats_badge.hide()
	var hidden: Image = await _render_image(viewport)
	card.stats_badge.show()
	var visible: Image = await _render_image(viewport)
	if not assert_test_true(hidden != null and visible != null and not hidden.is_empty()
			and not visible.is_empty(), "GPU must return nonempty rendered images"):
		return false
	var badge_pixels: int = _changed_pixels(hidden, visible, rect)
	var minimum_pixels: int = maxi(3, rect.size.x * rect.size.y / 30)
	if not assert_test_true(badge_pixels >= minimum_pixels,
			"Opaque badge must change rendered pixels over the card: %d / %d" % [badge_pixels, minimum_pixels]):
		return false

	# A second control checks the actual 1 / 1 glyphs, not just the background.
	card.power_value.visible = false
	card.stats_separator.visible = false
	card.life_value.visible = false
	card._stats_badge_surface.sync()
	var no_text: Image = await _render_image(viewport)
	card.power_value.visible = true
	card.stats_separator.visible = true
	card.life_value.visible = true
	card._stats_badge_surface.sync()
	var with_text: Image = await _render_image(viewport)
	if not assert_test_true(no_text != null and with_text != null and not no_text.is_empty()
			and not with_text.is_empty(), "GPU must return rendered glyph control images"):
		return false
	var glyph_pixels: int = _changed_pixels(no_text, with_text, rect)
	if not assert_test_true(glyph_pixels >= 1,
			"Rendered badge must contain visible 1 / 1 glyph pixels"):
		return false

	# Check the former shader against the same geometry and adverse sorting.
	# Some renderers may correctly depth-sort it, so report an inconclusive
	# counterfactual without failing the production-rendering assertions.
	var old_material: ShaderMaterial = badge_material.duplicate() as ShaderMaterial
	old_material.shader = Card.SURFACE_SHADER
	old_material.set_shader_parameter("card_texture", card._stats_badge_viewport.get_texture())
	for parameter: String in ["overflow_clip_enabled", "overflow_normal", "overflow_min", "overflow_max"]:
		old_material.set_shader_parameter(parameter, badge_material.get_shader_parameter(parameter))
	card.stats_badge.set_surface_override_material(0, old_material)
	var old_shader: Image = await _render_image(viewport)
	if not assert_test_true(old_shader != null and not old_shader.is_empty(),
			"GPU must return the old-shader control image"):
		return false
	var old_pixels: int = _changed_pixels(hidden, old_shader, rect)
	print("Badge GPU control pixels: opaque=", badge_pixels, " glyph=", glyph_pixels, " old=", old_pixels)
	if old_pixels * 4 >= badge_pixels:
		push_warning("The old shader did not reproduce the badge defect on this renderer; the counterfactual is inconclusive")
	return true
