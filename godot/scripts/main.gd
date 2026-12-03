extends Node3D
## Entry point. With --shots=<dir> it plays a scripted penalty and saves screenshots (used by CI previews).

var game: PenaltyGame


func _ready() -> void:
	game = PenaltyGame.new()
	add_child(game)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_run_shots(arg.substr(8))


func _snap(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])


func _run_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(1.6).timeout
	await _snap(dir, "01_aim")
	game.curve_step = 1
	game.power = 0.78
	await get_tree().create_timer(0.2).timeout
	await _snap(dir, "02_aim_curve")
	game.shoot_now(2.3, 1.9, 0.8, 1)
	await get_tree().create_timer(0.45).timeout
	await _snap(dir, "03_run_up")
	await get_tree().create_timer(0.35).timeout
	await _snap(dir, "04_strike")
	await get_tree().create_timer(0.35).timeout
	await _snap(dir, "05_flight")
	await get_tree().create_timer(0.7).timeout
	await _snap(dir, "06_result")
	get_tree().quit()
