class_name Hud
extends CanvasLayer

# How long the "GO!" flash lingers after the countdown reaches 0, before the
# countdown display hides for good. Purely cosmetic - unlike
# Game.COUNTDOWN_STEP_SECONDS this does not gate the tick loop in any way, so
# it has no effect on START_DELAY or on when the train actually starts moving.
const GO_FLASH_SECONDS := 0.3

var _game: Game
var _minimap: Minimap
var _label: Label
var _flash: ColorRect
var _flash_left := false
var _flash_time := 0.0
var _countdown: CenterContainer
var _countdown_label: Label
var _go_flash_time := 0.0


func setup(game: Game) -> void:
	_game = game
	_minimap = Minimap.new()
	_minimap.setup(game.sim)
	_minimap.position = Vector2(12, 12)
	add_child(_minimap)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_label.position = Vector2(-220, 12)
	add_child(_label)
	var catcher := Control.new()
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.gui_input.connect(_on_touch)
	add_child(catcher)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)  # after catcher, so the flash draws above it
	var pause := Button.new()
	pause.text = "II"
	pause.custom_minimum_size = Vector2(56, 44)
	pause.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause.position = Vector2(-68, 60)
	pause.pressed.connect(func() -> void: _game.show_pause())
	add_child(pause)  # after catcher, so the button receives taps first
	# PRESET_CENTER only moves the anchors; the label's top-left would land on
	# the screen centre and the text would spill down-right. A full-rect
	# CenterContainer centres by construction, at any screen size. Mouse
	# filter is IGNORE (both on the container and the label) so the countdown
	# never steals the tap-to-turn zones the catcher above covers.
	_countdown = CenterContainer.new()
	_countdown.set_anchors_preset(Control.PRESET_FULL_RECT)
	_countdown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_countdown)  # after catcher, so it draws above the HUD/tap zones
	_countdown_label = Label.new()
	_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_countdown_label.add_theme_font_size_override("font_size", 140)
	_countdown.add_child(_countdown_label)


# Pure tap->turn mapping, split out from _on_touch so it is testable without a
# live viewport: left half of the screen turns left, right half turns right.
static func _turn_for_tap(x: float, width: float) -> int:
	return TrainSim.TURN_LEFT if x < width / 2.0 else TrainSim.TURN_RIGHT


# Whether an event should produce exactly one turn. Godot synthesises a mouse
# click from every touch, so one tap arrives as BOTH a ScreenTouch and a
# MouseButton. Accepting both queued two turns, which the 2-deep buffer ran on
# consecutive ticks - a 180 spin straight into the train's own wagons. Trust
# mouse events only when they are not touch-derived. Split out from _on_touch
# so it is testable without a live viewport.
static func accepts_tap(event: InputEvent, emulating_mouse: bool) -> bool:
	if event is InputEventScreenTouch:
		return event.pressed
	if event is InputEventMouseButton:
		return event.pressed \
				and event.button_index == MOUSE_BUTTON_LEFT \
				and not emulating_mouse
	return false


func _on_touch(event: InputEvent) -> void:
	if not Hud.accepts_tap(event, Input.is_emulating_mouse_from_touch()):
		return
	var pressed_at: Vector2 = event.position
	var turn := Hud._turn_for_tap(pressed_at.x, _viewport_width())
	_game.sim.queue_turn(turn)
	_flash_left = turn == TrainSim.TURN_LEFT
	_flash_time = 0.15


func _viewport_width() -> float:
	return get_viewport().get_visible_rect().size.x


func _process(delta: float) -> void:
	if _game == null:
		return
	_label.text = "Level %d    Items left: %d" % [
		_game.level_number, _game.sim.remaining_items()]
	var n := _game.countdown_number()
	if n > 0:
		_countdown_label.text = str(n)
		_countdown.visible = true
		_go_flash_time = GO_FLASH_SECONDS  # (re)arm the GO! flash for when n hits 0
	elif _go_flash_time > 0.0:
		_countdown_label.text = "GO!"
		_countdown.visible = true
		_go_flash_time -= delta
	else:
		_countdown.visible = false
	if _flash_time > 0.0:
		_flash_time -= delta
		var w := _viewport_width()
		var h := get_viewport().get_visible_rect().size.y
		_flash.color = Color(1, 1, 1, 0.25 * _flash_time / 0.15)
		_flash.position = Vector2(0.0 if _flash_left else w - 60.0, 0.0)
		_flash.size = Vector2(60.0, h)
	else:
		_flash.color.a = 0.0
