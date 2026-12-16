extends RefCounted

const RoundGame = preload("res://egg_round.gd")
const PRIZES := ["糖果", "逢甲地瓜球", "珍珠奶茶", "大隻熊熊", "傳說級黃金熊熊"]


static func empty() -> Dictionary:
	return {"best": 0, "plays": 0, "perfect": 0, "taught": false,
		"dates": ["", "", "", "", ""], "scenes": []}


static func _scenes(book: Dictionary, score: int, perfect: bool) -> Array:
	var triggered := []
	if score == 480 and book.best < 480:
		triggered.append("max")
	if score >= 300 and book.best < 300:
		triggered.append("collection")
	if perfect and book.perfect == 0:
		triggered.append("perfect")
	if score > book.best:
		triggered.append("best")
	return triggered


static func finish(book: Dictionary, score: int, perfect: bool) -> Array:
	var triggered := _scenes(book, score, perfect)
	for scene in triggered:
		if scene not in book.scenes:
			book.scenes.append(scene)
	book.plays += 1
	book.perfect += int(perfect)
	book.best = maxi(book.best, score)
	var today := Time.get_date_string_from_system()
	for i in RoundGame.tier(score) + 1:
		if book.dates[i] == "":
			book.dates[i] = today
	return triggered


static func valid(book: Variant) -> bool:
	if not book is Dictionary or not book.get("taught") is bool:
		return false
	for field in ["best", "plays", "perfect"]:
		if not book.get(field) is int or book[field] < 0:
			return false
	if book.best > 480 or book.perfect > book.plays or (book.plays == 0 and book.best != 0):
		return false
	if not book.get("dates") is Array or book.dates.size() != PRIZES.size():
		return false
	var highest := RoundGame.tier(book.best) if book.plays > 0 else -1
	for i in PRIZES.size():
		var date = book.dates[i]
		if not date is String or (date == "") != (i > highest):
			return false
		if date != "" and (not date.match("????-??-??") or not date.replace("-", "").is_valid_int()):
			return false
	var expected := _scenes(empty(), book.best, book.perfect > 0)
	if not book.get("scenes") is Array or book.scenes.size() != expected.size():
		return false
	for scene in expected:
		if scene not in book.scenes:
			return false
	return true
