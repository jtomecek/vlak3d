class_name Hud
extends CanvasLayer

# How long the "GO!" flash lingers after the countdown reaches 0, before the
# countdown display hides for good. Purely cosmetic - unlike
# Game.COUNTDOWN_STEP_SECONDS this does not gate the tick loop in any way, so
# it has no effect on START_DELAY or on when the train actually starts moving.
const GO_FLASH_SECONDS := 0.3

# Tap-zone arrow hints are shown, during the countdown, only for these early
# levels. By level 4 a player who has completed 3 levels already knows tap
# left/tap right steers - showing the hint forever would just nag them, but
# one level is too few chances to actually notice a fading half-second hint,
# so a small handful of levels balances "teach it" against "don't nag".
const HINT_MAX_LEVEL := 3
const HINT_ALPHA := 0.35
const HINT_FADE_SECONDS := 0.5

# The pause button sits on top of the full-screen tap catcher, so a tap that
# misses it by a few pixels used to fall through and be read as "turn right" -
# a mis-tap did not merely fail, it steered the train into a wall. Give it a
# real touch target, keep it clear of the display's notch/gesture inset, and
# treat a halo around it as dead: a near miss does nothing at all.
const PAUSE_SIZE := Vector2(96, 96)
const PAUSE_EDGE_MARGIN := Vector2(40.0, 36.0)
const PAUSE_DEAD_ZONE := 48.0

var _game: Game
var _minimap: Minimap
var _label: Label
var _flash: ColorRect
var _flash_left := false
var _flash_time := 0.0
var _countdown: CenterContainer
var _countdown_label: Label
var _go_flash_time := 0.0
var _hints: ArrowHints
var _pause: Button


# Semi-transparent left/right arrows painted over the two tap zones. Purely
# a visual hint - MOUSE_FILTER_IGNORE keeps it out of the touch path - so it
# is implemented as a tiny procedural-draw Control rather than a new asset.
class ArrowHints extends Control:
	var alpha := 0.0

	func _draw() -> void:
		if alpha <= 0.0:
			return
		var w := size.x
		var h := size.y
		var s: float = min(w, h) * 0.07
		_draw_arrow(w * 0.25, h * 0.78, -1.0, s)
		_draw_arrow(w * 0.75, h * 0.78, 1.0, s)

	func _draw_arrow(cx: float, cy: float, dir: float, s: float) -> void:
		var tip := Vector2(cx + dir * s, cy)
		var back_x := cx - dir * s * 0.6
		var p1 := Vector2(back_x, cy - s * 0.9)
		var p2 := Vector2(back_x, cy + s * 0.9)
		var pts := PackedVector2Array([tip, p1, p2])
		# Dark outline first so the white fill reads against both the bright
		# sky and darker geometry behind it.
		draw_polyline(PackedVector2Array([tip, p1, p2, tip]), Color(0.0, 0.0, 0.0, alpha * 0.7), 3.0)
		draw_polygon(pts, PackedColorArray([Color(1.0, 1.0, 1.0, alpha)]))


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
	_pause = Button.new()
	_pause.text = "II"
	_pause.custom_minimum_size = PAUSE_SIZE
	_pause.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pause.position = _safe_pause_offset()
	_pause.pressed.connect(func() -> void: _game.pause_requested.emit())
	add_child(_pause)  # after catcher, so the button receives taps first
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
	_hints = ArrowHints.new()
	_hints.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hints)  # after catcher, so it draws above the tap zones too


# Whether the tap-zone arrow hint should appear at all on this level. Split
# out as a pure static so the "first few levels only" rule is testable
# without a live viewport.
static func hints_enabled_for_level(level_number: int) -> bool:
	return level_number <= HINT_MAX_LEVEL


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


## Top-right offset for the pause button, clear of any notch/gesture inset the
## display reports. Anchored top-right, so x is negative.
func _safe_pause_offset() -> Vector2:
	var inset := Vector2.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var full := DisplayServer.screen_get_size()
	# get_viewport() is null until this CanvasLayer is in the tree, which is
	# the case in headless tests; fall back to the plain margin then.
	var vp := get_viewport()
	if vp == null:
		return Vector2(-(PAUSE_SIZE.x + PAUSE_EDGE_MARGIN.x), PAUSE_EDGE_MARGIN.y)
	var view := vp.get_visible_rect().size
	if full.x > 0 and full.y > 0 and safe.size.x > 0:
		var right_gap := float(full.x - (safe.position.x + safe.size.x))
		inset = Vector2(right_gap * (view.x / float(full.x)),
				float(safe.position.y) * (view.y / float(full.y)))
	return Vector2(-(PAUSE_SIZE.x + PAUSE_EDGE_MARGIN.x + inset.x),
			PAUSE_EDGE_MARGIN.y + inset.y)


## True when a tap is on or near the pause button. Pure so it can be tested
## without a live viewport.
static func tap_is_dead(point: Vector2, pause_rect: Rect2, margin: float) -> bool:
	return pause_rect.grow(margin).has_point(point)


func _on_touch(event: InputEvent) -> void:
	if not Hud.accepts_tap(event, Input.is_emulating_mouse_from_touch()):
		return
	var pressed_at: Vector2 = event.position
	if _pause != null and Hud.tap_is_dead(pressed_at, _pause.get_global_rect(),
			PAUSE_DEAD_ZONE):
		# Missing the pause button must not steer the train.
		return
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
	var hint_target := HINT_ALPHA if (Hud.hints_enabled_for_level(_game.level_number) and _countdown.visible) else 0.0
	_hints.alpha = move_toward(_hints.alpha, hint_target, delta / HINT_FADE_SECONDS)
	_hints.queue_redraw()
