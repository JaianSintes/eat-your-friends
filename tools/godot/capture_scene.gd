extends SceneTree
## Opens a scene in a window and saves screenshots. Launched by tools/capture.py.
##
## User arguments: <scene> <output directory> <comma separated seconds>. The ones after
## them are for the game.


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("Expected: <scene> <output directory> <seconds>")
		quit(2)
		return
	_run.call_deferred(args[0], args[1], args[2].split_floats(","))


func _run(scene: String, output: String, times: PackedFloat64Array) -> void:
	if change_scene_to_file(scene) != OK:
		push_error("The scene could not be opened: %s" % scene)
		quit(1)
		return
	await scene_changed
	print("CAPTURE_STARTED ", scene)
	var elapsed: float = 0.0
	for time: float in times:
		if time > elapsed:
			await create_timer(time - elapsed).timeout
			elapsed = time
		await RenderingServer.frame_post_draw
		var path: String = output.path_join("%06.2fs.png" % time)
		if root.get_texture().get_image().save_png(path) != OK:
			push_error("The capture could not be saved: %s" % path)
			quit(1)
			return
		print("CAPTURE_SAVED ", path)
	print("CAPTURE_DONE")
	quit(0)
