extends RefCounted

const Combat = preload("res://combat.gd")
const Ink = preload("res://strike_ink.gd")
const GOLD := Color("ffda52")


static func stars(c: CanvasItem, center: Vector2, remaining: float) -> void:
	if remaining <= 0.0:
		return
	c.draw_rect(Rect2(center + Vector2(-32, 15), Vector2(64, 8)), Ink.INK)
	c.draw_rect(Rect2(center + Vector2(-30, 17), Vector2(60 * clampf(remaining / Combat.BOSS_STUN_DURATION, 0, 1), 4)), GOLD)
	for i in 3:
		var angle := i * TAU / 3.0 - remaining * 5.0
		var point := center + Vector2(cos(angle) * 34, sin(angle) * 8)
		var shape := PackedVector2Array()
		for j in 10:
			var theta := j * PI / 5.0 + angle * 0.4
			shape.append(point + Vector2(cos(theta), sin(theta)) * (13 if j % 2 == 0 else 6))
		c.draw_colored_polygon(shape, Ink.INK)
		for j in shape.size():
			shape[j] = point.lerp(shape[j], 0.72)
		c.draw_colored_polygon(shape, GOLD)
