# Checks that every plant's tooltip matches what the plant really does (issue #15).
#
#   1. Each "Health", "Water Usage", "Growth Duration" and "Harvest (points)"
#      number in a tooltip equals the value the plant's script sets.
#   2. No tooltip promises per-species regeneration or an area shield.
#   3. Producer healing: 0.3 hp per drink tick at 100% water, none below it,
#      capped at starting health.
#   4. Defender effect: a wind gust that hits a white pine spends its damage
#      on it, so a plant behind it is not hurt.
#   5. Sakura effect: +10 score per harvest, shown as such on the HUD.
#
# Run headless from the project root:
#   godot --headless --path . --script res://tests/plant_descriptions_test.gd
# Exits with status 1 if any check fails.
extends SceneTree

const PLANTS := ["sunflower", "tomato", "potato", "carrot", "corn", "bamboo",
	"white_pine", "cactus", "tropical_tree", "sakura"]

var _failures := 0
var _scene: Node
var _loop: Node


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
	_scene = current_scene
	_loop = _scene.get_node("GameLoop")
	_loop.set_process(false)

	for name in PLANTS:
		await _check_description(name)
	_check_healing()
	await _check_gust_blocking()
	await _check_sakura()

	_scene.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)


func _spawn(name: String) -> Plant:
	var p: Plant = load("res://plants/%s.tscn" % name).instantiate()
	_scene.get_node("Plants").add_child(p)
	return p


func _number(text: String, label: String) -> int:
	var re := RegEx.create_from_string(label + r"\s*=\s*(\d+)")
	var m := re.search(text)
	return int(m.get_string(1)) if m else -1


func _check_description(name: String) -> void:
	var p := _spawn(name)
	await process_frame
	p.set_process(false)
	var d := p.item_description
	_check(_number(d, "Health") == p.max_health, "%s: tooltip health %d == %d" % [name, _number(d, "Health"), p.max_health])
	_check(_number(d, "Water Usage") == p.water_usage, "%s: tooltip water usage %d == %d" % [name, _number(d, "Water Usage"), p.water_usage])
	if p is ProducerPlant:
		_check(_number(d, "Growth Duration") == p.grow_duration, "%s: tooltip growth %ds == %ds" % [name, _number(d, "Growth Duration"), p.grow_duration])
		_check(_number(d, r"Harvest \(points\)") == p.harvest, "%s: tooltip harvest %d == %d" % [name, _number(d, r"Harvest \(points\)"), p.harvest])
	var low := d.to_lower()
	_check(not low.contains("regeneration"), "%s: no per-species regeneration promised" % name)
	_check(not low.contains("around it") and not low.contains("range of shielding"), "%s: no area shield promised" % name)
	p.queue_free()
	await process_frame


func _check_healing() -> void:
	var p: Plant = load("res://plants/potato.tscn").instantiate()
	p.max_health = 50
	p.health = 40
	for i in 10:
		p._heal_from_water(1.0)
	# 10 x 0.3 adds up to just under 3.0 in floating point, so 2 or 3 hp.
	_check(p.health >= 42 and p.health <= 43, "10 drink ticks at 100%% water heal about 3 hp (40 -> %d)" % p.health)
	var before := p.health
	for i in 10:
		p._heal_from_water(0.99)
	_check(p.health == before, "below 100%% water there is no healing (%d)" % p.health)
	for i in 100:
		p._heal_from_water(2.0)
	_check(p.health == 50, "healing stops at starting health (%d)" % p.health)
	p.free()


func _check_gust_blocking() -> void:
	var pine := _spawn("white_pine")
	var crop := _spawn("potato")
	await process_frame
	pine.set_process(false)
	crop.set_process(false)
	var gust: WindGust = load("res://entities/wind_gust.tscn").instantiate()
	gust.damage = 12
	_scene.get_node("Weather").add_child(gust)
	gust.set_process(false)
	var pine_hp := pine.health
	var crop_hp := crop.health
	# The gust reaches the pine first, then the crop behind it.
	gust._on_area_entered(_hitbox(pine))
	gust._on_area_entered(_hitbox(crop))
	_check(pine.health == pine_hp - 12, "pine absorbs the gust's 12 damage (%d -> %d)" % [pine_hp, pine.health])
	_check(crop.health == crop_hp, "crop behind the pine takes no damage (%d)" % crop.health)
	_check(gust.is_queued_for_deletion(), "spent gust is removed")
	pine.queue_free()
	crop.queue_free()
	await process_frame


func _hitbox(p: Plant) -> Area2D:
	var a := Area2D.new()
	p.add_child(a)
	return a


func _check_sakura() -> void:
	var sakura := _spawn("sakura")
	await process_frame
	sakura.set_process(false)
	_loop.score = 0
	_loop._give_random_seed()
	_check(_loop.score == 10, "one sakura adds 10 score per harvest (got %d)" % _loop.score)
	_loop._update_score_stuff()
	var hud: String = _scene.get_node("HUD/ScoreAndTimer2").text
	_check(hud.contains("+(10) SCORE PER HARVEST FROM SAKURA"), "HUD shows the sakura bonus as score: " + hud.replace("\n", " | "))
	_check(not hud.contains("MULTIPLIER"), "HUD no longer calls it a multiplier")
	sakura.queue_free()
	await process_frame
