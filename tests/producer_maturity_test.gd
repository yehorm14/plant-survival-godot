# Deterministic check that plant_finished_growing fires once per maturity (issue #16).
#
# Run headless from the project root:
#   godot --headless --path . --script res://tests/producer_maturity_test.gd
# Exits with status 1 if any check fails.
extends SceneTree

const MATURE_FRAMES := 30

var _failures := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		printerr("FAIL: ", msg)
		_failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# change_scene sets current_scene before _ready, which the plant scripts rely on.
	change_scene_to_file("res://scenes/grass_map.tscn")
	await process_frame
	await process_frame
	var scene := current_scene
	scene.get_node("GameLoop").set_process(false)

	var plant: ProducerPlant = load("res://plants/potato.tscn").instantiate()
	scene.get_node("Plants").add_child(plant)
	await process_frame
	# Drive the plant by hand with fixed deltas instead of real time.
	plant.set_process(false)
	var emissions: Array = []
	plant.plant_finished_growing.connect(func(f): emissions.append(f))

	var last := plant.plant_stages - 1
	# Plenty of water, no drink ticks during the test.
	plant.nearby_water_perc = plant.water_usage * 2
	plant._time_until_next_water_drink = 1.0e9

	# Grow through every stage.
	for i in plant.plant_stages:
		plant._time_until_next_growth = 0.0
		plant._process(0.016)
	_check(plant.frame == last, "plant reached its final stage (frame %d)" % plant.frame)
	_check(emissions.size() == 1, "signal fired once on reaching maturity (got %d)" % emissions.size())

	# Many mature frames with enough water: no further emissions.
	for i in MATURE_FRAMES:
		plant._process(0.016)
	_check(emissions.size() == 1, "%d more mature frames add no emissions (got %d)" % [MATURE_FRAMES, emissions.size()])
	_check(plant.is_fully_grown, "plant stays fully grown")

	# Drought shrinks it one stage (Plant._process does frame - 1 on a dry
	# drink tick), then water returns and it grows back. That is a new
	# transition into maturity, so exactly one more emission.
	plant.frame = last - 1
	plant._process(0.016)
	_check(not plant.is_fully_grown, "shrunk plant is no longer fully grown")
	plant._time_until_next_growth = 0.0
	plant._process(0.016)
	_check(plant.frame == last, "plant grew back to its final stage")
	_check(emissions.size() == 2, "regrowing after drought fires one new event (got %d)" % emissions.size())
	for i in MATURE_FRAMES:
		plant._process(0.016)
	_check(emissions.size() == 2, "no repeats after regrowing (got %d)" % emissions.size())

	scene.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
