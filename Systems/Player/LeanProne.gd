extends Node3D

@export var lean_shift: float = 0.45
@export var lean_angle: float = 12.0
@export var lean_time: float = 0.22
@export var stance_time: float = 0.25
@export var hold_time: float = 0.4

@onready var cam: Camera3D = get_node_or_null("Camera3D") as Camera3D
@onready var player: CharacterBody3D = get_parent() as CharacterBody3D
@onready var col: CollisionShape3D = get_parent().get_node_or_null("CollisionShape3D") as CollisionShape3D

var lean_state: int = 0
var stance: int = 0
var tween: Tween
var stance_tween: Tween
var base_cam_y: float = 1.2
var head_yaw: float = 0.0
var head_pitch: float = 0.0
var c_down: bool = false
var c_timer: float = 0.0
var c_did_prone: bool = false
var space_down: bool = false
var space_timer: float = 0.0
var space_did_stand: bool = false

func _ready():
	if cam: base_cam_y = cam.position.y

func _is_c_held() -> bool:
	return Input.is_key_pressed(KEY_C) or Input.is_joy_button_pressed(0, JOY_BUTTON_B) or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_STICK)

func _is_space_held() -> bool:
	return Input.is_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)

func _process(d):
	var target_lean = 0
	if Input.is_action_pressed("lean_left"): target_lean -= 1
	if Input.is_action_pressed("lean_right"): target_lean += 1
	if target_lean != lean_state:
		lean_state = target_lean
		_apply_lean()
	var c_now = _is_c_held()
	if c_now and not c_down:
		c_down = true
		c_timer = 0.0
		c_did_prone = false
	elif c_now and c_down:
		c_timer += d
		if c_timer >= hold_time and not c_did_prone:
			c_did_prone = true
			_set_stance(2)
	elif not c_now and c_down:
		if not c_did_prone and c_timer < hold_time:
			if stance == 0: _set_stance(1)
			elif stance == 1: _set_stance(0)
			elif stance == 2: _set_stance(1)
		c_down = false
	var s_now = _is_space_held()
	if s_now and stance != 0 and not space_down:
		space_down = true
		space_timer = 0.0
		space_did_stand = false
	elif s_now and space_down:
		space_timer += d
		if space_timer >= hold_time and not space_did_stand:
			space_did_stand = true
			_set_stance(0)
	elif not s_now and space_down:
		if not space_did_stand and space_timer < hold_time and stance != 0:
			_set_stance(stance - 1)
		space_down = false

func _unhandled_input(e):
	if stance == 2 and cam and cam.current and e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		head_yaw = clampf(head_yaw - e.relative.x * 0.003, deg_to_rad(-150), deg_to_rad(150))
		head_pitch = clampf(head_pitch - e.relative.y * 0.003, deg_to_rad(-60), deg_to_rad(60))
		cam.rotation.y = head_yaw
		cam.rotation.x = head_pitch

func _apply_lean():
	if cam == null: return
	if tween: tween.kill()
	tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var shift = lean_shift * lean_state
	var angle = lean_angle * -lean_state
	if stance == 2:
		shift *= 1.2
		angle *= 1.5
	tween.tween_property(cam, "h_offset", shift, lean_time)
	tween.parallel().tween_property(cam, "rotation:z", deg_to_rad(angle), lean_time)

func _set_stance(new_stance: int):
	stance = new_stance
	if stance != 2:
		head_yaw = 0.0
		head_pitch = 0.0
		if cam: cam.rotation.y = 0.0
	var target_y = base_cam_y
	if stance == 1: target_y = base_cam_y - 0.4
	if stance == 2: target_y = base_cam_y - 0.85
	if stance_tween: stance_tween.kill()
	stance_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if cam:
		stance_tween.tween_property(cam, "position:y", target_y, stance_time)
	if col and col.shape is CapsuleShape3D:
		var cap = col.shape as CapsuleShape3D
		if stance == 0: cap.height = 1.8
		if stance == 1: cap.height = 1.2
		if stance == 2: cap.height = 0.6
		col.position.y = cap.height * 0.5
	_apply_lean()
