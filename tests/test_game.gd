extends RefCounted

# Keep the temporary directories alive until the test runner exits.
static var _directories: Array[DirAccess] = []


static func mount(parent: Node, scene: Node, title := false) -> void:
	var temp := DirAccess.create_temp("zhonggang-test")
	_directories.append(temp)
	scene.save_directory = temp.get_current_dir()
	if not title:
		scene.menu.page = ""
	parent.add_child(scene)
