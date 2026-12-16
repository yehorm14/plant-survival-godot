# Checks that the main menu keeps the title art's proportions and that the
# Play and How to play buttons stay clear of the title at phone and desktop
# sizes, before and after rotation (issue #22).
#
# The title "Plant." covers pixels x 40-133, y 39-60 of art/mainmenu.png
# (384 x 288), measured from the image's cyan lettering.
#
# Run headless from the project root:
#   godot --headless --path . --script res://tests/menu_layout_test.gd
# Exits with status 1 if any check fails.
extends SceneTree

const ART_SIZE := Vector2(384, 288)
const TITLE := Rect2(40, 39, 94, 22)
# Viewport sizes the project's canvas_items/expand stretch produces for these
# screens: 390x844 portrait, the same phone rotated, and 1280x800 desktop.
const SIZES := {
	"390x844": Vector2(384, 831),
	"844x390 (rotated)": Vector2(623, 288),
	"1280x800": Vector2(460, 288),
}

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
	var menu: Control = load("res://scenes/mainmenu.tscn").instantiate()
	root.add_child(menu)
	# Portrait, landscape, then portrait again to cover rotating back.
	for label in ["390x844", "844x390 (rotated)", "1280x800", "390x844"]:
		await _check_size(menu, label, SIZES[label])
	menu.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)


func _check_size(menu: Control, label: String, size: Vector2) -> void:
	menu.set_anchors_preset(Control.PRESET_TOP_LEFT)
	menu.position = Vector2.ZERO
	menu.size = size
	await process_frame
	await process_frame
	var backdrop: TextureRect = menu.get_node("Frame/Art/Backdrop")
	var art := backdrop.get_global_rect()
	var scale := art.size.x / ART_SIZE.x
	_check(is_equal_approx(art.size.y / art.size.x, ART_SIZE.y / ART_SIZE.x),
		"%s: art keeps its 4:3 proportions (%s)" % [label, art.size])
	_check(Rect2(Vector2.ZERO, size).encloses(art), "%s: art fits on screen" % label)
	var title := Rect2(art.position + TITLE.position * scale, TITLE.size * scale)
	for name in ["grass_map", "tutorial"]:
		var b: Button = menu.get_node("Frame/Art/Play/" + name)
		var r := b.get_global_rect()
		_check(not r.intersects(title), "%s: %s button %s clears the title %s" % [label, name, r, title])
		_check(Rect2(Vector2.ZERO, size).encloses(r), "%s: %s button is fully on screen" % [label, name])
		_check(b.visible and not b.disabled and b.mouse_filter == Control.MOUSE_FILTER_STOP,
			"%s: %s button is visible and tappable" % [label, name])
