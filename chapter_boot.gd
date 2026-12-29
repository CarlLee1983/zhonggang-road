extends Node

# Release templates require a project entry scene. Resolve main only after mounting shared.
func _ready() -> void:
	var browser = JavaScriptBridge.get_interface("window") if OS.has_feature("web") else null
	var split: bool = browser != null and browser.chapterReady != null and browser.chapterReady("enabled")
	if split and not ProjectSettings.load_resource_pack("/shared.pck", false):
		browser.chapterMounted("shared", false)
		return
	var scene = load("res://main.tscn")
	if scene != null:
		add_child(scene.instantiate())
	if split:
		browser.chapterMounted("shared", scene != null)
