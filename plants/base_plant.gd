extends AnimatedSprite2D
class_name Plant

@export var health:int = 50 :
	set(val):
		health = val
		if health <= 0:
			queue_free()
			
@export var plant_stages:int = 3
@export var drink_timer:int = 10
@export_multiline var item_description : String
@export var water_range = 1
@export var water_usage = 1
@export var _plant_original: Plant

var extra_bamboo_seeds: int = 0

var max_health: int
var nearby_water_perc: int = 0
var is_fully_grown: bool = true
var _active_time: float = 0.0
var _heal_fraction: float = 0.0
var _time_until_next_water_drink: float = 0.0

var water:bool = true

@onready var _active_layer: TileMapLayer = get_tree().current_scene.get_node("ActiveLayer")
@onready var game_state = get_tree().current_scene.get_node("GameState")
@onready var TILE_DATA = game_state.TILE_DATA

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	on_plant_ready()
	
	if process_mode == PROCESS_MODE_DISABLED:
		while true:
			if not get_tree():
				return
				
			await get_tree().process_frame
			if process_mode != PROCESS_MODE_DISABLED:
				break
	
	frame = 0
	on_start_grow()
	
	max_health = health
	
	nearby_water_perc = _scan_nearby_water_count()
	_time_until_next_water_drink = drink_timer

func on_start_grow():
	pass
	
func on_plant_ready():
	pass
	
func on_drink_water():
	pass
	
func death():
	queue_free()

func _process(delta: float) -> void:
	_active_time += delta
	_time_until_next_water_drink = max(_time_until_next_water_drink - delta, 0.0)
	if _time_until_next_water_drink == 0.0:
		_on_drink_tick()
		_time_until_next_water_drink = drink_timer
		
		var water_abundance = (float(nearby_water_perc) / float(water_usage))
		if water_abundance < 0.5:
			var next_frame = frame - 1
			if next_frame < 0:
				queue_free()
			else:
				frame = next_frame
		
func _on_drink_tick() -> void:
	nearby_water_perc = _scan_nearby_water_count()
	on_drink_water()
	
	_heal_from_water(float(nearby_water_perc) / float(water_usage))

# Healing is the same for every plant: on each drink tick with at least 100%
# water nearby, a plant heals 0.3 hp per 100% of water (so 0.3 hp at 100%,
# 0.6 hp at 200%), up to its starting health. There is no per-species
# regeneration stat (issue #15).
func _heal_from_water(perc: float) -> void:
	if perc >= 1.0:
		# health is an int, so keep the fractional part until it adds up
		_heal_fraction += perc * 0.3
		var whole := int(_heal_fraction)
		_heal_fraction -= whole
		if whole > 0:
			health = min(health + whole, max_health)

func _scan_nearby_water_count() -> int:
	var tile_pos := _active_layer.local_to_map(_active_layer.to_local(global_position))
	return game_state.scan_nearby_water(tile_pos, water_range)
