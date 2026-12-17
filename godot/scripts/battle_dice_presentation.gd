extends Control

const Badge = preload("res://scripts/battle_indicator_badge.gd")
const Speed = preload("res://scripts/battle_animation_speed.gd")
const ROLL := 0.32
const HOLD := 0.15
const FLIGHT := 0.23
const LARGE := 3.0

var pending: Array[Dictionary] = []
var elapsed := 0.0
var die: Control
var number: Label
var skip_button: Button
var roll_sound_index := 0


func _ready() -> void:
	name = "BattleDicePresentation"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 120
	die = Badge.create({"id": "dice", "number": "1", "tooltip_kind": "none"})
	die.size = die.custom_minimum_size
	die.pivot_offset = die.size * 0.5
	die.oversampling_with_scale = CanvasItem.OVERSAMPLING_WITH_SCALE_ENABLED
	# Keep cards moving behind the enlarged, hollow HUD icon out of the face.
	die.draw.connect(func() -> void:
		die.draw_circle(die.pivot_offset, 14.0, Color("#100f1a"))
	)
	number = die.get_child(1)
	add_child(die)
	skip_button = Button.new()
	get_parent()._style_button(skip_button, "건너뛰기", skip, Vector2(112, 40))
	add_child(skip_button)
	skip_button.size = skip_button.get_combined_minimum_size()
	skip_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	skip_button.position.y += 86.0
	skip()


func enqueue(faces: Array) -> void:
	if faces.is_empty() or DisplayServer.accessibility_should_reduce_animation() == 1:
		return
	var start_now := pending.is_empty()
	for face in faces:
		pending.append({"face": int(face), "target": null})
	if start_now:
		_start_roll()
	show()
	set_process(true)
	_pose()


func _start_roll() -> void:
	elapsed = 0.0
	get_parent().game_audio.effect("dice_roll_%d" % (roll_sound_index + 1))
	roll_sound_index = (roll_sound_index + 1) % 3


func bind_slots(slots: Dictionary) -> void:
	# Rebuilds replace the controls. Match newest first because ties discard
	# the oldest die. A roll discarded before landing has no destination.
	for i in range(pending.size() - 1, -1, -1):
		var item := pending[i]
		var matches: Array = slots.get(item.face, [])
		var target: Control = matches.pop_back()
		item.target = target
		if target != null:
			target.modulate.a = 0.45
	move_to_front.call_deferred()


func skip() -> void:
	for item in pending:
		if is_instance_valid(item.target):
			item.target.modulate.a = 1.0
	pending.clear()
	elapsed = 0.0
	hide()
	set_process(false)


func _process(delta: float) -> void:
	elapsed += Speed.advance(delta)
	if elapsed >= ROLL + HOLD + FLIGHT:
		var item: Dictionary = pending.pop_front()
		if is_instance_valid(item.target):
			item.target.modulate.a = 1.0
		if pending.is_empty():
			skip()
			return
		_start_roll()
	_pose()


func _pose() -> void:
	var current := pending[0]
	var spin := clampf(elapsed / ROLL, 0.0, 1.0)
	var flight := smoothstep(ROLL + HOLD, ROLL + HOLD + FLIGHT, elapsed)
	var center := size * 0.5
	var large_scale := LARGE * (0.70 + 0.30 * smoothstep(0.0, 0.1, elapsed))
	var zoom := lerpf(large_scale, 1.0, flight)
	die.rotation = -TAU * (1.0 - spin) * (1.0 - spin)
	# Cosmetic intermediate faces never advance the battle RNG.
	number.text = str(current.face if spin >= 1.0 else 1 + (int(spin * 9.0) * 7 + 3) % 20)
	die.modulate.a = 1.0
	if is_instance_valid(current.target):
		var target: Control = current.target
		var destination := get_global_transform().affine_inverse() * target.get_global_rect().get_center()
		center = center.lerp(destination, flight)
		center.y -= sin(PI * flight) * 44.0
	else:
		center.y += 42.0 * flight
		die.modulate.a = 1.0 - flight
	die.scale = Vector2.ONE * zoom
	die.position = center - die.pivot_offset
