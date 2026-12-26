extends Node3D

@export var mouse_sens: float = 0.003
@export var stick_sens: float = 2.5
@export var eye_height: float = 1.4

var yaw: float = 0.0
var pitch: float = 0.0
var free_look: bool = false
var touch_orbit: bool = false
var current_height: float = 1.4

@onready var player = get_parent() as CharacterBody3D
@onready var testcam: Camera3D = get_node_or_null("SpringArm3D/TestCamera") as Camera3D

func _ready():
	top_level = true
	current_height = eye_height
	if player:
		yaw = player.rotation.y
		rotation.y = yaw
		global_position = player.global_position + Vector3(0, eye_height, 0)

func _process(d):
	if player:
		var target_height = eye_height
		var lean = player.get_node_or_null("LeanProne")
		if lean:
			if lean.stance == 1: target_height -= 0.4
			if lean.stance == 2: target_height -= 0.85
		current_height = lerpf(current_height, target_height, clampf(10.0 * d, 0.0, 1.0))
		global_position = player.global_position + Vector3(0, current_height, 0)
	free_look = testcam != null and testcam.current and (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or touch_orbit)
	var rx = Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var ry = Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if testcam and testcam.current and (absf(rx) > 0.15 or absf(ry) > 0.15):
		yaw -= rx * stick_sens * d
		pitch = clampf(pitch - ry * stick_sens * d, deg_to_rad(-50), deg_to_rad(50))
		rotation.y = yaw
		rotation.x = pitch

func sync_to_player():
	if player:
		yaw = player.rotation.y
		pitch = 0.0
		var bodycam = player.get_node_or_null("LeanProne/Camera3D") as Camera3D
		if bodycam:
			pitch = clampf(bodycam.rotation.x, deg_to_rad(-50), deg_to_rad(50))
		free_look = false
		touch_orbit = false
		rotation.y = yaw
		rotation.x = pitch
		global_position = player.global_position + Vector3(0, current_height, 0)

func _unhandled_input(e):
	if testcam == null or not testcam.current: return
	if e is InputEventScreenTouch:
		touch_orbit = e.pressed
		return
	if e is InputEventScreenDrag:
		yaw -= e.relative.x * mouse_sens
		pitch = clampf(pitch - e.relative.y * mouse_sens, deg_to_rad(-50), deg_to_rad(50))
		rotation.y = yaw
		rotation.x = pitch
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * mouse_sens
		pitch = clampf(pitch - e.relative.y * mouse_sens, deg_to_rad(-50), deg_to_rad(50))
		rotation.y = yaw
		rotation.x = pitch
