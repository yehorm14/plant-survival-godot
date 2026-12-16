# Deterministic check that losing the last plant ends the round at once (issue #23).
#
# Scenario: the run is going, the player has a seed selected and the mouse held
# down on a free tile, and the last plant dies before the next process tick.
# The round must end as a loss and the pending placement must not be accepted,
# so it cannot turn into a win when the timer runs out.
#
# Run headless from the project root:
#   godot --headless --path . --script res://tests/last_plant_loss_test.gd
# Exits with status 1 on any failed check, and also on a hang (timeout).
extends SceneTree

const GAME_SCENE := "res://scenes/grass_map.tscn"
const DURATION := 2.0
const RNG_SEED := 7
const TIMEOUT_SEC := 30.0

var _failures := 0
var _scene: Node
var _loop: Node
var _gs: Node
var _game_over_calls: Array = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		printerr("FAIL: ", msg)
		_failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(TIMEOUT_SEC).timeout.connect(func():
		printerr("FAIL: timed out after %ss" % TIMEOUT_SEC)
		quit(1))

	change_scene_to_file(GAME_SCENE)
	await process_frame
	await process_frame
	_scene = current_scene
	_loop = _scene.get_node("GameLoop")
	_gs = _scene.get_node("GameState")
	_loop.game_duration_seconds = int(DURATION)
	_loop._time_left = DURATION
	_loop._rng.seed = RNG_SEED
	# No harvests or events during the test.
	_loop.seed_interval = 1000.0
	_loop.event_interval = 1000.0
	_loop.game_over.connect(func(won): _game_over_calls.append(won))
	for i in 5:
		await process_frame

	var plants: Node = _scene.get_node("Plants")
	var tiles := _placeable_tiles(2)
	_check(tiles.size() == 2, "found two placeable tiles")

	# Start the run with one plant, placed through the real input path.
	await _place(tiles[0])
	_check(plants.get_child_count() == 1, "first plant placed")
	for i in 3:
		await process_frame
	_check(_loop._game_started, "run started")

	# Same frame: select a replacement seed, hold the mouse on a free tile,
	# then lose the last plant. No process tick runs in between.
	_gs.inventory.slots[0].amount = 1
	_gs.seed_selected(_gs.inventory.slots[0].seed, 0)
	var pos := Vector2(tiles[1] * 16) + Vector2(8, 8)
	_mouse_move(pos)
	_mouse_button(pos, true)
	for p in plants.get_children():
		p.free()
	# The loss is judged at the end of this frame, before the next frame's
	# placement runs.
	await process_frame
	_check(_game_over_calls == [false], "round ended as a loss before the next tick (got %s)" % [_game_over_calls])

	# Let the held placement and the old win check have their chances.
	for i in 30:
		await process_frame
	_mouse_button(pos, false)
	# Wait past the timer, when the old code would have declared a win.
	await create_timer(DURATION + 0.5).timeout

	_check(plants.get_child_count() == 0, "no replacement plant was accepted (plants: %d)" % plants.get_child_count())
	_check(_game_over_calls == [false], "game_over fired exactly once, as a loss (got %s)" % [_game_over_calls])
	_check(_scene.get_node("HUD/YouScored").text.begins_with("YOU LOST"), "end screen says YOU LOST")

	await _check_teardown_is_not_a_loss()

	quit(1 if _failures > 0 else 0)


# Leaving the scene mid-round (window close or scene change) frees every plant.
# That must not report a loss.
func _check_teardown_is_not_a_loss() -> void:
	change_scene_to_file(GAME_SCENE)
	await process_frame
	await process_frame
	var scene := current_scene
	var loop: Node = scene.get_node("GameLoop")
	var calls: Array = []
	loop.game_over.connect(func(won): calls.append(won))
	_gs = scene.get_node("GameState")
	var tile: Vector2i = _placeable_tiles(1)[0]
	await _place(tile)
	for i in 3:
		await process_frame
	_check(loop._game_started and scene.get_node("Plants").get_child_count() == 1, "second round started")
	change_scene_to_file("res://scenes/mainmenu.tscn")
	for i in 5:
		await process_frame
	_check(calls.is_empty(), "leaving the scene mid-round emits no game_over (got %s)" % [calls])


func _place(tile: Vector2i) -> void:
	_gs.seed_selected(_gs.inventory.slots[0].seed, 0)
	var pos := Vector2(tile * 16) + Vector2(8, 8)
	_mouse_move(pos)
	await process_frame
	_mouse_button(pos, true)
	await process_frame
	await process_frame
	_mouse_button(pos, false)
	await process_frame


func _placeable_tiles(n: int) -> Array:
	var out := []
	for t in _gs.bgLayer.get_used_cells():
		if _gs.can_place_at(Vector2(t)):
			# Keep the two tiles apart so the first plant cannot block the second.
			if out.is_empty() or (out[0] as Vector2i).distance_to(t) > 4:
				out.append(t)
				if out.size() == n:
					break
	return out


func _mouse_move(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	root.push_input(ev)


func _mouse_button(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	root.push_input(ev)
