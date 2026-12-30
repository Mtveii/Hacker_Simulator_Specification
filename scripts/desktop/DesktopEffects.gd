class_name DesktopEffects
extends RefCounted

const TWEEN_META: String = "__desktop_effect_tween"

static func stop_tweens(control: Control) -> void:
	if control == null:
		return
	if not control.has_meta(TWEEN_META):
		return
	var active: Variant = control.get_meta(TWEEN_META)
	if active is Tween and (active as Tween).is_running():
		(active as Tween).stop()
	control.remove_meta(TWEEN_META)

static func play_open(control: Control, profile: OsVisualProfile, enabled: bool = true) -> void:
	if not enabled or control == null:
		return
	stop_tweens(control)
	var dur: float = profile.anim_open_seconds
	var tw: Tween = control.create_tween()
	control.set_meta(TWEEN_META, tw)
	match profile.anim_name:
		"pop":
			control.scale = Vector2(0.96, 0.96)
			control.modulate.a = 0.25
			tw.set_parallel(true)
			tw.tween_property(control, "scale", Vector2(1, 1), dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(control, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		"scale":
			control.scale = Vector2(0.94, 0.94)
			control.modulate.a = 0.0
			tw.set_parallel(true)
			tw.tween_property(control, "scale", Vector2(1, 1), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(control, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_:
			control.modulate.a = 0.0
			tw.tween_property(control, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

static func play_minimize(control: Control, profile: OsVisualProfile, enabled: bool = true) -> void:
	if not enabled or control == null:
		return
	stop_tweens(control)
	var tw: Tween = control.create_tween()
	control.set_meta(TWEEN_META, tw)
	match profile.anim_name:
		"scale":
			tw.set_parallel(true)
			tw.tween_property(control, "scale", Vector2(0.2, 0.2), profile.anim_open_seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			tw.tween_property(control, "modulate:a", 0.0, profile.anim_open_seconds)
		"pop":
			tw.set_parallel(true)
			tw.tween_property(control, "scale", Vector2(0.85, 0.85), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(control, "modulate:a", 0.0, 0.12)
		_:
			tw.tween_property(control, "modulate:a", 0.0, 0.12)
