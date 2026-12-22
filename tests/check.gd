extends SceneTree
func _init() -> void:
	var bad := 0
	for d in ["res://sim", "res://game"]:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				var s := load(d + "/" + f) as GDScript
				if s == null or not s.can_instantiate(): bad += 1
	print("COMPILA: %s" % ("OK" if bad == 0 else "%d script con errori" % bad))
	quit(bad)
