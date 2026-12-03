class_name PenaltyGame
extends Node3D
## The penalty shoot-out: aim with a drag, hold to charge, bend with the curl buttons, lift to kick.
## One game rule set, one camera, one kicker, one keeper. The keeper is judged by where his
## animated hands and body really are when the ball arrives.

enum State { AIM, CHARGE, KICK, FLIGHT, RESULT }

const SPOT := Vector3(0.0, 0.15, 0.0)
const GOAL_Z := Stadium.GOAL_Z
const CHARGE_SECONDS := 1.1
const MIN_HOLD := 0.14
const SWEET_CENTRE := 0.78
const SWEET_HALF := 0.18
const CURVE_BULGE := 1.3
const AIM_X := 5.2
const AIM_Y_MAX := 3.1

var state: State = State.AIM
var aim := Vector2(1.7, 1.55)
var curve_step := 0
var power := 0.0
var score_goals := 0
var score_shots := 0
var message := ""
var message_kind := ""

var cam: Camera3D
var stadium: Stadium
var kicker: Actor
var keeper: Actor
var ball: MeshInstance3D
var hud: PenaltyHud
var meta: Dictionary = {}

var _charge_from := 0.0
var _drag_last := Vector2.ZERO
var _dragging := false
var _t := 0.0
var _kick_t := 0.0
var _flight_t := 0.0
var _flight_len := 0.5
var _flight_start := SPOT
var _flight_end := Vector3.ZERO
var _flight_arc := 0.4
var _flight_curve := 0.0
var _ball_vel := Vector3.ZERO
var _free_ball := false
var _result_t := 0.0
var _rng := RandomNumberGenerator.new()
var _spin := Vector3.ZERO
var _saved := false


func _ready() -> void:
	_rng.randomize()
	meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/clip_meta.json"))
	stadium = Stadium.new()
	add_child(stadium)
	_build_camera()
	_build_ball()
	_build_players()
	hud = PenaltyHud.new()
	hud.game = self
	var layer := CanvasLayer.new()
	layer.add_child(hud)
	add_child(layer)
	_reset_round()


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 38.0
	cam.near = 0.1
	cam.far = 250.0
	cam.position = Vector3(0.5, 2.7, -7.2)
	add_child(cam)
	cam.look_at(Vector3(0.0, 1.15, GOAL_Z), Vector3.UP)
	cam.current = true


func _build_ball() -> void:
	ball = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.15
	sphere.height = 0.30
	sphere.radial_segments = 32
	sphere.rings = 16
	ball.mesh = sphere
	var img := Image.create(512, 256, true, Image.FORMAT_RGBA8)
	img.fill(Color(0.97, 0.97, 0.95))
	var centres: Array[Vector2] = [Vector2(90.0, 0.0), Vector2(-90.0, 0.0)]
	for k in 5:
		centres.append(Vector2(26.57, float(k) * 72.0))
		centres.append(Vector2(-26.57, float(k) * 72.0 + 36.0))
	for c in centres:
		var cx: float = (c.y / 360.0 + 0.5) * 512.0
		var cy: float = (0.5 - c.x / 180.0) * 256.0
		var ry: float = 24.0
		var rx: float = ry / maxf(cos(deg_to_rad(c.x)), 0.25)
		for y in range(int(cy - ry), int(cy + ry) + 1):
			for x in range(int(cx - rx), int(cx + rx) + 1):
				var dx: float = (float(x) - cx) / rx
				var dy: float = (float(y) - cy) / ry
				if dx * dx + dy * dy <= 1.0 and y >= 0 and y < 256:
					img.set_pixel(posmod(x, 512), y, Color(0.07, 0.07, 0.09))
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.45
	ball.material_override = mat
	add_child(ball)


func _build_players() -> void:
	kicker = Actor.new()
	add_child(kicker)
	kicker.setup(null, Color(0.92, 0.93, 0.93), Color(0.02, 0.33, 0.15))
	keeper = Actor.new()
	add_child(keeper)
	keeper.setup(Color(0.95, 0.62, 0.05), Color(0.08, 0.08, 0.10), Color(0.95, 0.62, 0.05), Color(0.42, 0.26, 0.18))


func _kicker_home() -> Vector3:
	var foot: Array = meta["penalty_kick"]["foot_at_contact"]
	return Vector3(SPOT.x - float(foot[0]), 0.0, SPOT.z - float(foot[2]))


func _reset_round() -> void:
	state = State.AIM
	curve_step = 0
	power = 0.0
	_free_ball = false
	_saved = false
	_ball_vel = Vector3.ZERO
	_spin = Vector3.ZERO
	ball.position = SPOT
	ball.rotation = Vector3.ZERO
	kicker.position = _kicker_home()
	kicker.play("stand")
	keeper.position = Vector3(0.1, 0.0, GOAL_Z - 0.35)
	keeper.rotation.y = PI
	keeper.model.scale = Vector3.ONE
	keeper.play("gk_idle")
	message = ""
	message_kind = ""


func _process(delta: float) -> void:
	_t += delta
	match state:
		State.CHARGE:
			power = clampf((_now() - _charge_from) / CHARGE_SECONDS, 0.0, 1.0)
		State.KICK:
			_kick_t += delta
			if _kick_t >= float(meta["penalty_kick"]["contact_time"]):
				_launch()
		State.FLIGHT:
			_step_flight(delta)
		State.RESULT:
			_step_free_ball(delta)
			_result_t += delta
			if _result_t > 2.6:
				_reset_round()
	if _free_ball and state != State.RESULT:
		_step_free_ball(delta)
	if hud:
		hud.queue_redraw()


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func _input(event: InputEvent) -> void:
	if state == State.KICK or state == State.FLIGHT or state == State.RESULT:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var curve_hit := hud.curve_hit(event.position)
			if curve_hit != 0:
				curve_step = 0 if curve_step == curve_hit else curve_hit
				return
			_dragging = true
			_drag_last = event.position
			state = State.CHARGE
			_charge_from = _now()
			power = 0.0
		elif _dragging:
			_dragging = false
			if state == State.CHARGE:
				if _now() - _charge_from < MIN_HOLD:
					state = State.AIM
					power = 0.0
				else:
					_start_kick()
	elif event is InputEventMouseMotion and _dragging:
		var d: Vector2 = event.position - _drag_last
		_drag_last = event.position
		var scale := hud.pixels_to_metres()
		aim.x = clampf(aim.x + d.x * scale, -AIM_X, AIM_X)
		aim.y = clampf(aim.y - d.y * scale, 0.1, AIM_Y_MAX)


func shoot_now(ax: float, ay: float, p: float, c: int) -> void:
	aim = Vector2(ax, ay)
	curve_step = c
	power = p
	_start_kick()


func _start_kick() -> void:
	state = State.KICK
	_kick_t = 0.0
	kicker.play("penalty_kick")


func _launch() -> void:
	state = State.FLIGHT
	_flight_t = 0.0
	var p := power
	var tx := aim.x
	var ty := aim.y
	if p > SWEET_CENTRE + SWEET_HALF:
		var over := (p - (SWEET_CENTRE + SWEET_HALF)) / (1.0 - (SWEET_CENTRE + SWEET_HALF))
		ty += over * 1.7
		tx += _rng.randf_range(-1.0, 1.0) * over * 1.1
	var under := 0.0
	if p < SWEET_CENTRE - SWEET_HALF:
		under = ((SWEET_CENTRE - SWEET_HALF) - p) / (SWEET_CENTRE - SWEET_HALF)
		ty = maxf(0.08, ty - under * 0.9)
	_flight_len = lerpf(0.95, 0.42, p) + under * 0.35
	_flight_start = ball.position
	_flight_end = Vector3(tx, maxf(ty, 0.1), GOAL_Z)
	_flight_arc = 0.28 + 0.18 * p
	_flight_curve = float(curve_step) * CURVE_BULGE
	_spin = Vector3(-18.0 * p, 0.0, float(curve_step) * 10.0)
	_keeper_react(tx, ty)


func _keeper_react(tx: float, ty: float) -> void:
	var side := 1.0
	if absf(tx) < 0.9 and _rng.randf() < 0.35:
		keeper.play("gk_block", 1.4)
		return
	if _rng.randf() < 0.55:
		side = signf(tx) if tx != 0.0 else 1.0
	else:
		side = -signf(tx) if tx != 0.0 else -1.0
	keeper.model.scale = Vector3(1.0 if side > 0.0 else -1.0, 1.0, 1.0)
	var reach := float(meta["gk_dive"]["contact_time"])
	var speed := clampf(reach / maxf(_flight_len - 0.08, 0.2), 1.0, 2.6)
	keeper.play("gk_dive", speed)


func flight_point(s: float, start: Vector3, end: Vector3, arc: float, curve: float) -> Vector3:
	var p := start.lerp(end, s)
	var bump := 4.0 * s * (1.0 - s)
	p.y += arc * bump
	p.x += curve * bump
	return p


func _step_flight(delta: float) -> void:
	_flight_t += delta
	var s := minf(_flight_t / _flight_len, 1.0)
	var prev := ball.position
	ball.position = flight_point(s, _flight_start, _flight_end, _flight_arc, _flight_curve)
	ball.rotate_x(_spin.x * delta)
	ball.rotate_z(_spin.z * delta)
	if s >= 1.0:
		var v := (ball.position - prev) / maxf(delta, 0.001)
		_resolve(v)


func _body_points() -> Array[Vector3]:
	var pts: Array[Vector3] = []
	for part in ["RightHand", "LeftHand"]:
		pts.append(keeper.bone_world(part))
	return pts


func _resolve(v: Vector3) -> void:
	state = State.RESULT
	_result_t = 0.0
	score_shots += 1
	var b := ball.position
	var saved := false
	for h in _body_points():
		if h.distance_to(b) < 0.62:
			saved = true
	for part in ["Head", "Spine1", "Hips", "LeftFoot", "RightFoot", "LeftLeg", "RightLeg", "LeftForeArm", "RightForeArm"]:
		if keeper.bone_world(part).distance_to(b) < 0.42:
			saved = true
	var inside := absf(b.x) < Stadium.GOAL_HALF - 0.12 and b.y < Stadium.GOAL_HEIGHT - 0.12 and b.y > 0.0
	var post := (absf(absf(b.x) - Stadium.GOAL_HALF) < 0.16 and b.y < Stadium.GOAL_HEIGHT + 0.1) or (absf(b.y - Stadium.GOAL_HEIGHT) < 0.16 and absf(b.x) < Stadium.GOAL_HALF + 0.1)
	if saved and inside:
		message = "SAVED"
		message_kind = "saved"
		kicker.play("disappointed")
		keeper.model.scale = Vector3.ONE
		keeper.play("gk_cheer")
		_ball_vel = Vector3(_rng.randf_range(-3.0, 3.0), 3.0, -6.5)
		_free_ball = true
		_saved = true
	elif inside:
		score_goals += 1
		message = "GOAL"
		message_kind = "goal"
		kicker.play("victory")
		keeper.play("gk_miss")
		_ball_vel = v * 0.35
		_free_ball = true
	elif post:
		message = "POST"
		message_kind = "miss"
		kicker.play("disappointed")
		_ball_vel = Vector3(-signf(b.x) * 2.0, 2.0, -5.0)
		_free_ball = true
	else:
		message = "MISSED"
		message_kind = "miss"
		kicker.play("disappointed")
		_ball_vel = v * 0.8
		_free_ball = true


func _step_free_ball(delta: float) -> void:
	if not _free_ball:
		return
	_ball_vel.y -= 9.8 * delta
	_ball_vel *= (1.0 - 0.35 * delta)
	var p := ball.position + _ball_vel * delta
	if p.y < 0.15:
		p.y = 0.15
		_ball_vel.y = -_ball_vel.y * 0.5
		_ball_vel.x *= 0.85
		_ball_vel.z *= 0.85
	var inside_net := absf(p.x) < Stadium.GOAL_HALF and p.z > GOAL_Z and p.y < Stadium.GOAL_HEIGHT
	if inside_net:
		if p.z > GOAL_Z + Stadium.GOAL_DEPTH - 0.1:
			p.z = GOAL_Z + Stadium.GOAL_DEPTH - 0.1
			_ball_vel.z = -absf(_ball_vel.z) * 0.12
			_ball_vel.x *= 0.4
		if absf(p.x) > Stadium.GOAL_HALF - 0.1:
			p.x = signf(p.x) * (Stadium.GOAL_HALF - 0.1)
			_ball_vel.x *= -0.2
	ball.position = p
	ball.rotate_x(_ball_vel.z * delta * 3.0)
	ball.rotate_z(-_ball_vel.x * delta * 3.0)
	if _ball_vel.length() < 0.15 and p.y <= 0.16:
		_free_ball = false
