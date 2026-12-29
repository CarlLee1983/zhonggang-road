extends RefCounted

var window: Object
var mount := ProjectSettings.load_resource_pack
var waiting := ""
var _mounted := {}
var _requested := {}


func _init() -> void:
	if OS.has_feature("web"):
		var browser := JavaScriptBridge.get_interface("window")
		if browser.chapterReady != null and browser.chapterReady("enabled"):
			window = browser


func _needed(pack: String) -> Array[String]:
	var packs: Array[String] = []
	if window != null and not _mounted.has(pack):
		if pack != "chapter_01" and not _mounted.has("late_shared"):
			packs.append("late_shared")
		packs.append(pack)
	return packs


func prefetch(pack: String) -> void:
	for name in _needed(pack):
		if not _requested.has(name):
			_requested[name] = true
			window.requestChapter(name, false)


func require(pack: String) -> bool:
	var needed := _needed(pack)
	if needed.is_empty():
		return true
	waiting = pack
	for name in needed:
		window.requestChapter(name, true)
	return poll()


func poll() -> bool:
	for name in _needed(waiting):
		if not window.chapterReady(name):
			return false
		var ok: bool = mount.call("/%s.pck" % name, false)
		window.chapterMounted(name, ok)
		if not ok:
			return false
		_mounted[name] = true
	waiting = ""
	return true
