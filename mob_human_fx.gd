extends RefCounted

const BossVfx = preload("res://boss_vfx.gd")
const Combat = preload("res://combat.gd")
const LocalHumansView = preload("res://local_humans_view.gd")
const Station = preload("res://station.gd")
const SHEET := preload("res://assets/fx/mob_human_vfx.png")

# Offsets from the sole in the right-facing art. Follow the pulled-back hand
# in poses 2/3, then the leading edge of the fist, bandage or bag in 12/13.
const HANDS := {
	"melee": [Vector2(-25, -60), Vector2(-30, -90), Vector2(108, -79), Vector2(49, -79)],
	"heavy": [Vector2(-50, -100), Vector2(-38, -144), Vector2(128, -92), Vector2(100, -66)],
	"mummy": [Vector2(-50, -78), Vector2(-48, -94), Vector2(180, -94), Vector2(156, -78)],
	"shopper": [Vector2(-78, -44), Vector2(-86, -98), Vector2(134, -82), Vector2(88, -44)],
	"skater": [Vector2(-62, -64), Vector2(-62, -66)],
	"dash": [Vector2(-56, -56), Vector2(-54, -88)],
	"violet": [Vector2(-60, -54), Vector2(-60, -66)],
}
# Rear shoe in LocalHumansView.CHARGE_FRAMES order.
const SHOES := {
	"dash": [Vector2(-70, -4), Vector2(-72, -4), Vector2(-94, -4),
		Vector2(-66, -4), Vector2(-84, -4), Vector2(-52, -4)],
	"violet": [Vector2(-62, -4), Vector2(-72, -4), Vector2(-90, -4),
		Vector2(-36, -14), Vector2(-74, -4), Vector2(-58, -4)],
	"skater": [Vector2(-86, -4), Vector2(-82, -4), Vector2(-64, -22),
		Vector2(-46, -4), Vector2(-28, -4), Vector2(-46, -4)],
}


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, pose: int) -> void:
	if foe.pose not in ["warn", "punch", "charge"]:
		return
	var style := "melee" if foe._style.is_empty() else foe._style
	if style == "dash" and foe.kind == 2:
		style = "violet"
	var socket: Vector2
	var row: int
	var duration: float
	match foe.pose:
		"warn":
			socket = HANDS[style][pose - 2]
			row = 8
			duration = float(Combat.street_attack(foe.street_move).get("warn", Station.MELEE_WARN))
		"charge":
			socket = SHOES[style][LocalHumansView.CHARGE_FRAMES.find(pose)]
			row = 12
			duration = Combat.charge_time(foe)
		"punch":
			socket = HANDS[style][2 + pose - LocalHumansView.STRIKE]
			row = 4 if style in ["heavy", "shopper"] else 0
			duration = 0.22
	socket *= LocalHumansView.sprite_scale(foe.kind, foe._style)
	var progress := 1.0 - foe._pose_time / duration
	var frame := row + clampi(floori(progress * 4.0), 0, 3)
	BossVfx.draw(canvas, SHEET, feet.round() + socket * Vector2(foe.facing, 1), frame, foe.facing)
