extends CharacterBody3D

@export var walk_speed: float = 4.0
@export var sprint_speed: float = 5.2
@export var crouch_speed: float = 2.0
@export var prone_speed: float = 0.8
@export var jump_force: float = 2.8
@export var gravity: float = 9.8
@export var mouse_sens: float = 0.003
@export var friction: float = 40.0
@export var turn_speed: float = 14.0
@export var accel: float = 30.0

@onready var lean_prone = get_node_or_null("LeanProne")
@onready var cam: Camera3D = get_node_or_null("LeanProne/Camera3D") as Camera3D
@onready var anim_player: AnimationPlayer = get_node_or_null("quit/AnimationPlayer") as AnimationPlayer
@onready var orbit_pivot = get_node_or_null("OrbitPivot")
@onready var orbit_cam: Camera3D = get_node_or_null("OrbitPivot/SpringArm3D/TestCamera") as Camera3D

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta):
	if not is_on_floor():
		velocity.y -= gravity * delta
	var stance = 0
	if lean_prone: stance = lean_prone.stance
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var speed = walk_speed
	if Input.is_action_pressed("sprint") and stance == 0 and input_dir.y < -0.5:
		speed = sprint_speed
	if stance == 1: speed = crouch_speed
	if stance == 2: speed = prone_speed
	var third_person = orbit_cam != null and orbit_cam.current
	var free_look = third_person and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if third_person and not free_look and orbit_pivot:
		rotation.y = lerp_angle(rotation.y, orbit_pivot.yaw, clampf(turn_speed * delta, 0.0, 1.0))
	var move_yaw = rotation.y
	if third_person and not free_look and orbit_pivot:
		move_yaw = orbit_pivot.yaw
	var target_vel = Vector3.ZERO
	if input_dir != Vector2.ZERO:
		var dir = (Basis(Vector3.UP, move_yaw) * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		target_vel = dir * speed * minf(input_dir.length(), 1.0)
	var rate = accel
	if input_dir == Vector2.ZERO: rate = friction
	if not is_on_floor(): rate *= 0.35
	velocity.x = move_toward(velocity.x, target_vel.x, rate * delta)
	velocity.z = move_toward(velocity.z, target_vel.z, rate * delta)
	if Input.is_action_just_pressed("jump") and stance == 0 and is_on_floor():
		velocity.y = jump_force
	move_and_slide()
	if anim_player:
		var target = "Idle_002"
		var anim_speed = 1.0
		if not is_on_floor():
			target = "Jump_002"
		elif stance == 1:
			target = "Crouch_Idle_002" if input_dir == Vector2.ZERO else "Crouch_Fwd_002"
		elif stance == 2:
			target = "Idle_002"
		elif input_dir != Vector2.ZERO:
			target = "Jog_Fwd_002"
			if speed == sprint_speed: anim_speed = 1.15
			elif input_dir.y > 0.5: anim_speed = 0.7
			elif absf(input_dir.x) > 0.5 and absf(input_dir.y) < 0.5: anim_speed = 0.85
		if anim_player.current_animation != target:
			anim_player.play(target)
		anim_player.speed_scale = anim_speed

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if e is InputEventMouseMotion:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: return
		if orbit_cam and orbit_cam.current: return
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): return
		rotate_y(-e.relative.x * mouse_sens)
		if cam:
			cam.rotation.x = clampf(cam.rotation.x - e.relative.y * mouse_sens, deg_to_rad(-80), deg_to_rad(80))
