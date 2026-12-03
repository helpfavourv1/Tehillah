class_name Stadium
extends Node3D
## Night stadium: striped pitch, markings, goal with net, stepped stands with an animated crowd,
## advertising boards and floodlights. Everything is generated in code so no art files are needed.

const GOAL_Z := 11.0
const GOAL_HALF := 3.66
const GOAL_HEIGHT := 2.44
const GOAL_DEPTH := 2.0
const POST_R := 0.06

const GRASS_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 dark_col = vec3(0.022, 0.16, 0.045);
uniform vec3 light_col = vec3(0.045, 0.23, 0.066);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float stripe = mod(floor(wp.z / 4.0), 2.0);
	vec3 base = mix(dark_col, light_col, stripe);
	float n = texture(noise_tex, wp.xz * 0.045).r;
	float fine = texture(noise_tex, wp.xz * 0.9).r;
	base *= 0.86 + 0.22 * n + 0.08 * fine;
	ALBEDO = base;
	ROUGHNESS = 0.95;
}
"""

const CROWD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D person : filter_linear_mipmap;
uniform float dim = 0.62;
varying vec4 inst;
varying float seed;
void vertex() {
	inst = COLOR;
	seed = float(INSTANCE_ID);
	float bob = max(0.0, sin(TIME * (2.2 + fract(seed * 0.37) * 2.5) + seed)) * 0.05 * step(0.45, fract(seed * 0.173));
	VERTEX.y += bob;
}
void fragment() {
	vec4 t = texture(person, UV);
	vec3 skins[4] = vec3[4](vec3(0.96, 0.78, 0.62), vec3(0.78, 0.55, 0.38), vec3(0.52, 0.34, 0.22), vec3(0.30, 0.19, 0.12));
	int si = int(clamp(floor(inst.a * 3.99), 0.0, 3.0));
	vec3 col = t.r * inst.rgb + t.g * skins[si];
	float a = max(t.r, t.g);
	if (a < 0.5) discard;
	ALBEDO = col * dim * (0.75 + 0.25 * UV.y);
}
"""

const NET_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;
uniform sampler2D net_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 tiles = vec2(10.0, 4.0);
void fragment() {
	float a = texture(net_tex, UV * tiles).a;
	ALBEDO = vec3(0.92);
	ALPHA = a * 0.55;
}
"""

var _lines_mat: StandardMaterial3D
var _post_mat: StandardMaterial3D


func _ready() -> void:
	_build_environment()
	_build_pitch()
	_build_markings()
	_build_goal()
	_build_stands()
	_build_boards()
	_build_floodlights()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.015, 0.03, 0.10)
	sky_mat.sky_horizon_color = Color(0.10, 0.14, 0.26)
	sky_mat.ground_horizon_color = Color(0.10, 0.14, 0.26)
	sky_mat.ground_bottom_color = Color(0.02, 0.03, 0.06)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.48, 0.66)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color(0.09, 0.12, 0.22)
	env.fog_density = 0.006
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	sun.light_color = Color(0.92, 0.95, 1.0)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 38.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25.0, 200.0, 0.0)
	fill.light_color = Color(0.55, 0.65, 1.0)
	fill.light_energy = 0.35
	add_child(fill)


func _build_pitch() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.04
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	var sh := Shader.new()
	sh.code = GRASS_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("noise_tex", tex)
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120.0, 130.0)
	mi.mesh = plane
	mi.material_override = mat
	mi.position = Vector3(0.0, 0.0, 20.0)
	add_child(mi)

	var run_off := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400.0, 400.0)
	run_off.mesh = pm
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.03, 0.05, 0.04)
	run_off.material_override = dm
	run_off.position = Vector3(0.0, -0.05, 20.0)
	add_child(run_off)


func _line(a: Vector3, b: Vector3, width: float = 0.12) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	var d := b - a
	box.size = Vector3(width, 0.01, d.length())
	mi.mesh = box
	mi.material_override = _lines_mat
	mi.position = (a + b) * 0.5 + Vector3(0.0, 0.012, 0.0)
	mi.rotation.y = atan2(d.x, d.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_markings() -> void:
	_lines_mat = StandardMaterial3D.new()
	_lines_mat.albedo_color = Color(0.96, 0.97, 0.96)
	_lines_mat.roughness = 0.9
	var gl := GOAL_Z
	_line(Vector3(-30.0, 0, gl), Vector3(30.0, 0, gl))
	var px := 20.16
	var pz := gl - 16.5
	_line(Vector3(-px, 0, gl), Vector3(-px, 0, pz))
	_line(Vector3(px, 0, gl), Vector3(px, 0, pz))
	_line(Vector3(-px, 0, pz), Vector3(px, 0, pz))
	var sx := 9.16
	var sz := gl - 5.5
	_line(Vector3(-sx, 0, gl), Vector3(-sx, 0, sz))
	_line(Vector3(sx, 0, gl), Vector3(sx, 0, sz))
	_line(Vector3(-sx, 0, sz), Vector3(sx, 0, sz))
	# penalty spot at z = 0
	var spot := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.13
	cm.bottom_radius = 0.13
	cm.height = 0.01
	spot.mesh = cm
	spot.material_override = _lines_mat
	spot.position = Vector3(0.0, 0.014, 0.0)
	add_child(spot)
	# arc drawn as short segments on the far side of the spot, trimmed to the box line
	var last := Vector3.ZERO
	var started := false
	for i in range(0, 61):
		var ang2: float = lerpf(-1.1, 1.1, float(i) / 60.0)
		var pt := Vector3(sin(ang2) * 9.15, 0.0, cos(ang2) * 9.15)
		if pt.z < pz:
			started = false
			continue
		if started:
			_line(last, pt, 0.12)
		last = pt
		started = true
	_post_mat = StandardMaterial3D.new()
	_post_mat.albedo_color = Color(0.97, 0.97, 0.97)
	_post_mat.roughness = 0.35
	_post_mat.metallic = 0.1


func _cyl(from: Vector3, to: Vector3, r: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = from.distance_to(to)
	cm.radial_segments = 10
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = (from + to) * 0.5
	var dir := (to - from).normalized()
	var up := Vector3.UP
	if abs(dir.dot(up)) > 0.999:
		mi.rotation = Vector3.ZERO
	else:
		var axis := up.cross(dir).normalized()
		mi.transform.basis = Basis(axis, up.angle_to(dir))
	add_child(mi)


func _build_goal() -> void:
	var z := GOAL_Z
	var h := GOAL_HEIGHT
	var w := GOAL_HALF
	_cyl(Vector3(-w, 0, z), Vector3(-w, h, z), POST_R, _post_mat)
	_cyl(Vector3(w, 0, z), Vector3(w, h, z), POST_R, _post_mat)
	_cyl(Vector3(-w - POST_R, h, z), Vector3(w + POST_R, h, z), POST_R, _post_mat)
	var back := z + GOAL_DEPTH
	_cyl(Vector3(-w, h, z), Vector3(-w, 1.0, back), 0.035, _post_mat)
	_cyl(Vector3(w, h, z), Vector3(w, 1.0, back), 0.035, _post_mat)
	_cyl(Vector3(-w, 1.0, back), Vector3(w, 1.0, back), 0.035, _post_mat)
	_cyl(Vector3(-w, 0, back), Vector3(-w, 1.0, back), 0.035, _post_mat)
	_cyl(Vector3(w, 0, back), Vector3(w, 1.0, back), 0.035, _post_mat)

	var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	for i in 64:
		for t in 3:
			img.set_pixel(i, t, Color(1, 1, 1, 1))
			img.set_pixel(t, i, Color(1, 1, 1, 1))
	img.generate_mipmaps()
	var net_tex := ImageTexture.create_from_image(img)
	var sh := Shader.new()
	sh.code = NET_SHADER
	var back_mat := ShaderMaterial.new()
	back_mat.shader = sh
	back_mat.set_shader_parameter("net_tex", net_tex)
	back_mat.set_shader_parameter("tiles", Vector2(w * 2.0 * 3.0, 1.0 * 4.0))
	var side_mat := ShaderMaterial.new()
	side_mat.shader = sh
	side_mat.set_shader_parameter("net_tex", net_tex)
	side_mat.set_shader_parameter("tiles", Vector2(GOAL_DEPTH * 3.0, h * 3.0))
	var top_mat := ShaderMaterial.new()
	top_mat.shader = sh
	top_mat.set_shader_parameter("net_tex", net_tex)
	top_mat.set_shader_parameter("tiles", Vector2(w * 2.0 * 3.0, GOAL_DEPTH * 3.0))

	var qb := MeshInstance3D.new()
	var pb := QuadMesh.new()
	pb.size = Vector2(w * 2.0, 1.0 + 0.02)
	qb.mesh = pb
	qb.material_override = back_mat
	qb.position = Vector3(0.0, 0.5, back)
	qb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(qb)
	var qb2 := MeshInstance3D.new()
	var pb2 := QuadMesh.new()
	pb2.size = Vector2(w * 2.0, h - 1.0)
	qb2.mesh = pb2
	var back_slope_mat := back_mat
	qb2.material_override = back_slope_mat
	var mid := Vector3(0.0, (h + 1.0) * 0.5, (z + back) * 0.5)
	qb2.position = mid
	qb2.rotation.x = -atan2(GOAL_DEPTH, h - 1.0) + PI * 0.5
	qb2.scale = Vector3(1.0, sqrt(GOAL_DEPTH * GOAL_DEPTH + (h - 1.0) * (h - 1.0)) / (h - 1.0), 1.0)
	qb2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(qb2)
	for s in [-1.0, 1.0]:
		var qs := MeshInstance3D.new()
		var ps := QuadMesh.new()
		ps.size = Vector2(GOAL_DEPTH, h)
		qs.mesh = ps
		qs.material_override = side_mat
		qs.position = Vector3(s * w, h * 0.5, z + GOAL_DEPTH * 0.5)
		qs.rotation.y = PI * 0.5
		qs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(qs)


func _build_stands() -> void:
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color(0.17, 0.18, 0.21)
	concrete.roughness = 0.9
	var person_img := Image.create(64, 96, true, Image.FORMAT_RGBA8)
	person_img.fill(Color(0, 0, 0, 0))
	for y in 96:
		for x in 64:
			var dx := float(x) - 32.0
			var head_d := Vector2(dx, float(y) - 22.0).length()
			if head_d < 13.0:
				person_img.set_pixel(x, y, Color(0, 1, 0, 1))
			else:
				var shoulder := 38.0 + 6.0 * (1.0 - pow(abs(dx) / 32.0, 2.0))
				if float(y) > 34.0 and abs(dx) < 30.0 and float(y) < 96.0 and float(y) > 96.0 - shoulder * 1.4:
					person_img.set_pixel(x, y, Color(1, 0, 0, 1))
	person_img.generate_mipmaps()
	var person_tex := ImageTexture.create_from_image(person_img)
	var csh := Shader.new()
	csh.code = CROWD_SHADER
	var crowd_mat := ShaderMaterial.new()
	crowd_mat.shader = csh
	crowd_mat.set_shader_parameter("person", person_tex)

	var palette: Array[Color] = [
		Color(0.85, 0.15, 0.15), Color(0.95, 0.95, 0.95), Color(0.1, 0.45, 0.9), Color(0.95, 0.8, 0.1),
		Color(0.05, 0.6, 0.3), Color(0.9, 0.45, 0.1), Color(0.55, 0.2, 0.7), Color(0.1, 0.1, 0.12),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# behind the goal, rows rising away from the pitch; the rest of the bowl wraps both sides
	_stand(Vector3(0.0, 0.0, 17.0), 0.0, 84.0, 24, concrete, crowd_mat, palette, rng)
	_stand(Vector3(-26.0, 0.0, 6.0), PI * 0.5, 70.0, 11, concrete, crowd_mat, palette, rng)
	_stand(Vector3(26.0, 0.0, 6.0), -PI * 0.5, 70.0, 11, concrete, crowd_mat, palette, rng)
	_roof(Vector3(0.0, 21.0, 36.0), Vector2(96.0, 38.0), concrete)
	var strip_mat := StandardMaterial3D.new()
	strip_mat.albedo_color = Color(1, 1, 1)
	strip_mat.emission_enabled = true
	strip_mat.emission = Color(1.0, 0.96, 0.85)
	strip_mat.emission_energy_multiplier = 1.1
	for i in 4:
		var sm := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(80.0, 0.1, 0.4)
		sm.mesh = sb
		sm.material_override = strip_mat
		sm.position = Vector3(0.0, 20.55, 22.0 + float(i) * 5.2)
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sm)


func _stand(origin: Vector3, yaw: float, width: float, rows: int, concrete: Material, crowd_mat: Material, palette: Array[Color], rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.position = origin
	root.rotation.y = yaw
	add_child(root)
	var row_depth := 0.9
	var row_rise := 0.70
	var spacing := 0.46
	var cols := int(width / spacing)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.50, 0.75)
	mm.mesh = quad
	mm.instance_count = rows * cols
	var idx := 0
	for r in rows:
		var depth := 0.4 + float(r) * row_depth
		var height := 0.6 + float(r) * row_rise
		var step := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(width, height, row_depth + 0.02)
		step.mesh = b
		step.material_override = concrete
		step.position = Vector3(0.0, height * 0.5 - 0.0, depth)
		step.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(step)
		for c in cols:
			var x := -width * 0.5 + (float(c) + rng.randf_range(0.1, 0.9)) * spacing
			var seat_y := height + 0.38 + rng.randf_range(-0.03, 0.03)
			var t := Transform3D(Basis(), Vector3(x, seat_y, depth - row_depth * 0.35))
			mm.set_instance_transform(idx, t)
			var col: Color = palette[rng.randi() % palette.size()]
			col.a = float(rng.randi() % 4) / 4.0 + 0.1
			mm.set_instance_color(idx, col)
			idx += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = crowd_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 50.0
	root.add_child(mmi)
	var wall := MeshInstance3D.new()
	var wb := BoxMesh.new()
	var top_h := 0.6 + float(rows) * row_rise
	wb.size = Vector3(width, top_h + 6.0, 0.6)
	wall.mesh = wb
	wall.material_override = concrete
	wall.position = Vector3(0.0, (top_h + 6.0) * 0.5, 0.4 + float(rows) * row_depth + 0.4)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(wall)


func _roof(center: Vector3, size: Vector2, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(size.x, 0.6, size.y)
	mi.mesh = b
	mi.material_override = mat
	mi.position = center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_boards() -> void:
	var colours: Array[Color] = [Color(0.30, 0.10, 0.50), Color(0.05, 0.40, 0.45), Color(0.55, 0.12, 0.12), Color(0.08, 0.30, 0.55)]
	var words: Array[String] = ["SELAH", "HALLELUJAH", "PRAISE HIM", "TEHILLAH"]
	var z := GOAL_Z + 5.6
	for i in 4:
		var panel := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(9.0, 0.95, 0.12)
		panel.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_color = colours[i]
		m.emission_enabled = true
		m.emission = colours[i] * 0.55
		panel.material_override = m
		panel.position = Vector3(-13.5 + float(i) * 9.0, 0.48, z)
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(panel)
		var label := Label3D.new()
		label.text = words[i]
		label.font_size = 96
		label.pixel_size = 0.0075
		label.modulate = Color(1, 1, 1)
		label.outline_size = 0
		label.position = Vector3(0.0, 0.0, -0.075)
		label.rotation.y = PI
		panel.add_child(label)
	for s in [-1.0, 1.0]:
		var side := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.12, 0.95, 60.0)
		side.mesh = sb
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.06, 0.28, 0.50)
		sm.emission_enabled = true
		sm.emission = Color(0.04, 0.16, 0.30)
		side.material_override = sm
		side.position = Vector3(s * 24.0, 0.48, 6.0)
		side.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(side)


func _build_floodlights() -> void:
	var mast_mat := StandardMaterial3D.new()
	mast_mat.albedo_color = Color(0.25, 0.26, 0.3)
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(1, 1, 1)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(1.0, 0.97, 0.9)
	glow_mat.emission_energy_multiplier = 3.0
	for p in [Vector3(-22.0, 0.0, 24.0), Vector3(22.0, 0.0, 24.0), Vector3(-26.0, 0.0, -2.0), Vector3(26.0, 0.0, -2.0)]:
		_cyl(p, p + Vector3(0.0, 22.0, 0.0), 0.35, mast_mat)
		var bank := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(5.0, 2.8, 0.3)
		bank.mesh = bm
		bank.material_override = glow_mat
		bank.position = p + Vector3(0.0, 22.5, 0.0)
		bank.look_at_from_position(bank.position, Vector3(0.0, 0.0, 8.0), Vector3.UP)
		bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bank)
