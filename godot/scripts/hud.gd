class_name PenaltyHud
extends Control
## Everything drawn on top of the 3D scene: crosshair, predicted path, power meter,
## curl buttons, score and the result banner. Drawn in one pass so it never flickers.

var game: PenaltyGame

const ACCENT := Color(0.18, 0.78, 0.46)
const PANEL := Color(0.05, 0.07, 0.10, 0.78)
const PANEL_ON := Color(0.18, 0.78, 0.46, 0.95)
const TEXT := Color(0.97, 0.98, 1.0)
const DIM := Color(0.75, 0.80, 0.88, 0.85)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _size() -> Vector2:
	return get_viewport_rect().size


func curve_rect(dir: int) -> Rect2:
	var s := _size()
	var w := minf(s.x * 0.17, 128.0)
	var y := s.y * 0.835
	if dir < 0:
		return Rect2(s.x * 0.05, y, w, w)
	return Rect2(s.x * 0.95 - w, y, w, w)


func meter_rect() -> Rect2:
	var s := _size()
	var left := curve_rect(-1)
	var right := curve_rect(1)
	var x0 := left.end.x + s.x * 0.04
	var x1 := right.position.x - s.x * 0.04
	return Rect2(x0, left.position.y + left.size.y * 0.30, x1 - x0, left.size.y * 0.40)


func curve_hit(p: Vector2) -> int:
	if curve_rect(-1).grow(10.0).has_point(p):
		return -1
	if curve_rect(1).grow(10.0).has_point(p):
		return 1
	return 0


func pixels_to_metres() -> float:
	var a := game.cam.unproject_position(Vector3(-1.0, 1.0, PenaltyGame.GOAL_Z))
	var b := game.cam.unproject_position(Vector3(1.0, 1.0, PenaltyGame.GOAL_Z))
	return 2.0 / maxf(absf(b.x - a.x), 1.0) * 1.15


func _goal_screen(p: Vector3) -> Vector2:
	return game.cam.unproject_position(p)


func _round_rect(r: Rect2, col: Color, radius: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius))
	draw_style_box(sb, r)


func _draw() -> void:
	if game == null or game.cam == null:
		return
	var s := _size()
	var font := ThemeDB.fallback_font
	var show_aim := game.state == PenaltyGame.State.AIM or game.state == PenaltyGame.State.CHARGE
	if show_aim:
		_draw_path()
		_draw_crosshair()
		_draw_controls(font)
	_draw_score(font, s)
	if game.message != "":
		_draw_banner(font, s)
	if show_aim and game.state == PenaltyGame.State.AIM:
		var hint := "Drag to aim  ·  hold to charge  ·  lift to kick"
		var fs := int(s.x * 0.042)
		var tw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		draw_string(font, Vector2((s.x - tw) * 0.5, s.y * 0.968), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, DIM)


func _draw_crosshair() -> void:
	var c := _goal_screen(Vector3(game.aim.x, game.aim.y, PenaltyGame.GOAL_Z))
	var r := 26.0
	var col := ACCENT
	draw_arc(c, r, 0.0, TAU, 40, col, 4.0, true)
	draw_arc(c, r * 0.35, 0.0, TAU, 20, col, 3.0, true)
	for a in [0.0, PI * 0.5, PI, PI * 1.5]:
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * (r + 4.0), c + d * (r + 16.0), col, 4.0, true)


func _draw_path() -> void:
	var start := PenaltyGame.SPOT
	var end := Vector3(game.aim.x, game.aim.y, PenaltyGame.GOAL_Z)
	var curve := float(game.curve_step) * PenaltyGame.CURVE_BULGE
	var n := 14
	for i in range(1, n):
		var s := float(i) / float(n)
		var p := game.flight_point(s, start, end, 0.30, curve)
		var q := _goal_screen(p)
		var r := lerpf(9.0, 3.5, s)
		draw_circle(q, r, Color(1, 1, 1, lerpf(0.95, 0.35, s)))


func _draw_controls(font: Font) -> void:
	for dir: int in [-1, 1]:
		var r := curve_rect(dir)
		var on: bool = game.curve_step == dir
		_round_rect(r, PANEL_ON if on else PANEL, r.size.x * 0.28)
		var c := r.get_center()
		var k := r.size.x * 0.26
		var sgn := float(dir)
		var col := Color(0.04, 0.06, 0.08) if on else TEXT
		# an arrow that bends toward its side
		var pts := PackedVector2Array([
			c + Vector2(-sgn * k * 0.2, k * 1.0),
			c + Vector2(sgn * k * 0.55, k * 0.35),
			c + Vector2(sgn * k * 0.55, -k * 0.4),
		])
		draw_polyline(pts, col, 6.0, true)
		var tip := c + Vector2(sgn * k * 0.55, -k * 0.4)
		draw_polyline(PackedVector2Array([tip + Vector2(-k * 0.38, k * 0.18), tip, tip + Vector2(k * 0.38, k * 0.18)]), col, 6.0, true)
	var m := meter_rect()
	_round_rect(m, PANEL, m.size.y * 0.5)
	var lo := PenaltyGame.SWEET_CENTRE - PenaltyGame.SWEET_HALF
	var hi := PenaltyGame.SWEET_CENTRE + PenaltyGame.SWEET_HALF
	var zone := Rect2(m.position.x + m.size.x * lo, m.position.y + 4.0, m.size.x * (hi - lo), m.size.y - 8.0)
	_round_rect(zone, Color(0.18, 0.78, 0.46, 0.30), zone.size.y * 0.5)
	var fill := m.size.x * game.power
	if fill > 2.0:
		var in_zone := game.power >= lo and game.power <= hi
		var fc := ACCENT if in_zone else Color(0.95, 0.62, 0.15)
		_round_rect(Rect2(m.position.x + 4.0, m.position.y + 4.0, maxf(fill - 8.0, 6.0), m.size.y - 8.0), fc, (m.size.y - 8.0) * 0.5)


func _draw_score(font: Font, s: Vector2) -> void:
	var fs := int(s.x * 0.06)
	var txt := "%d / %d" % [game.score_goals, game.score_shots]
	var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
	var r := Rect2((s.x - tw) * 0.5 - 28.0, s.y * 0.035, tw + 56.0, fs * 1.6)
	_round_rect(r, PANEL, r.size.y * 0.5)
	draw_string(font, Vector2(r.position.x + 28.0, r.position.y + fs * 1.18), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TEXT)


func _draw_banner(font: Font, s: Vector2) -> void:
	var fs := int(s.x * 0.15)
	var col := ACCENT if game.message_kind == "goal" else (Color(1.0, 0.72, 0.2) if game.message_kind == "saved" else Color(1.0, 0.45, 0.4))
	var tw := font.get_string_size(game.message, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
	var y := s.y * 0.42
	draw_string(font, Vector2((s.x - tw) * 0.5 + 4.0, y + 4.0), game.message, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.55))
	draw_string(font, Vector2((s.x - tw) * 0.5, y), game.message, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
