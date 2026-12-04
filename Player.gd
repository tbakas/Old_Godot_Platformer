extends KinematicBody2D

const UP = Vector2(0, -1)
const LEFT = Vector2(-1, 0)
const RIGHT = Vector2(1, 0)
const DOWN = Vector2(0, 1)
const ACCELERATION = 0.4
const AIR_ACCELERATION = 0.1
const DECCELERATION = 0.6
const AIR_DECCELERATION = 0.2
var res_pos = Vector2.ZERO
var JUMP_HEIGHT = 6 * Global.TILE_SIZE
# time to peak of the jump
const JUMP_TIME = 0.45
# fall time = JUMP_TIME * FALL_TIME_RATIO
const FALL_TIME_RATIO = 0.8
const GRAPPEL_SPEED = 30 * Global.TILE_SIZE
# max speed player can slide down a wall
const SLIDE_VELOCITY = Global.TILE_SIZE * 15

var velocity = Vector2.ZERO
var direction = 0
var left = 0
var right = 0
const MOVE_SPEED = 8.5 * Global.TILE_SIZE
# normal vector of collision
var normal = Vector2.ZERO
var collision

# from projectile motion equations
var jump_velocity = - 2 * JUMP_HEIGHT / JUMP_TIME
var weak_gravity =  - jump_velocity / JUMP_TIME
var strong_gravity = weak_gravity / pow(FALL_TIME_RATIO, 2)

var is_grounded = false
var was_grounded = false
var is_walled = false
var is_jumping = false
var begun_swinging = false

var hook_tangent = Vector2.ZERO
var hook_norm = Vector2.ZERO
# tangental acceleration constant while swinging
const SWING_ACCEL = 150
# tangental velocity while swinging
var swing_velocity = 0
var theta1 = 0
var theta2 = 0
var omega = 0
var alpha = 0
var rope_len = 0
# linear air drag constant for swinging
const K = .2
const SNAP = Vector2(0, Global.TILE_SIZE)


onready var sprites = get_node("AnimatedSprite")
onready var jump_timer = get_node("JumpTimer")
onready var coyote_timer = get_node('CoyoteTimer')
onready var hook_timer = get_node("HookTimer")

onready var hook = get_node("../Hook")
onready var player_state_machine = get_node("PlayerSM")

func _ready():
	res_pos = position
	
func apply_gravity(delta):
	# having stronger gravity on the way down makes
	# jumping feel less floaty
	if velocity.y < 0:
		velocity.y += weak_gravity * delta
	else:
		velocity.y += strong_gravity * delta
	if is_walled and velocity.y > SLIDE_VELOCITY:
		if collision.collider_velocity.y > 0:
			velocity.y = SLIDE_VELOCITY + collision.collider_velocity.y
		else:
			velocity.y = SLIDE_VELOCITY

func apply_acceleration(delta):
	velocity.x = lerp(velocity.x, direction * MOVE_SPEED, get_acceleration())

func apply_movement():
	was_grounded = is_grounded
	if is_jumping:
		velocity = move_and_slide(velocity, UP)
	else:
		velocity = move_and_slide_with_snap(velocity, SNAP, UP)
	
	for i in get_slide_count():
		collision = get_slide_collision(i)
		if collision.normal == DOWN and collision.collider_velocity.y > 0:
			velocity.y = 1.5 * collision.collider_velocity.y
		# assumes you only collided once, maybe implement crushing later?
		normal = collision.normal
			
	is_grounded = is_on_floor()
	is_walled = is_on_wall()


func jump():
	velocity.y = jump_velocity
	jump_timer.stop()
	coyote_timer.stop()

func flip_sprite():
	if sign(velocity.x) == 1:
		sprites.flip_h = false
	elif sign(velocity.x) == -1:
		sprites.flip_h = true

func handle_move_input():
	# determines horizontal direction player is holding
	left = - int(Input.is_action_pressed("left"))
	right = int(Input.is_action_pressed("right"))
	direction = left + right

func get_acceleration():
	# determines if acclerating or deccelerating and whether on ground or in air
	if sign(velocity.x) == direction:
		return ground_or_air_acceleration(ACCELERATION, AIR_ACCELERATION)
	else:
		return ground_or_air_acceleration(DECCELERATION, AIR_DECCELERATION)

func ground_or_air_acceleration(ground_accel, air_accel):
	if is_grounded:
		return ground_accel
	else:
		return air_accel

func grappel():
	# moves player towards where the hook hit
	hook.displacement = hook.position - position
	velocity = hook.displacement.normalized() * GRAPPEL_SPEED
	velocity = move_and_slide(velocity, UP)	
	if get_slide_count() > 0:
		# cancels if player collides with anything
		player_state_machine.stop_hook()
		is_grounded = is_on_floor()
		is_walled = is_on_wall()
		hook.reset()
		for i in get_slide_count():
			collision = get_slide_collision(i)
			normal = collision.normal

func swing_movement(delta):
	if begun_swinging:
		hook_norm = (position - hook.position)
		rope_len = hook_norm.length()
		hook_norm = hook_norm.normalized()
		hook_tangent = hook_norm.tangent()
		omega = hook_tangent.dot(velocity) / rope_len
		theta1 = sign(hook_norm.x) * acos(hook_norm.y)
		begun_swinging = false
	alpha = (direction * SWING_ACCEL - strong_gravity * sin(theta1)) / rope_len - K * omega
	omega += alpha * delta
	theta2 = theta1 + omega * delta
	
	velocity = rope_len * Vector2(sin(theta2) - sin(theta1), cos(theta2) - cos(theta1)) / delta
	velocity = move_and_slide(velocity, UP)
	theta1 = theta2
	if get_slide_count() > 0:
		# cancels if player collides with anything
		player_state_machine.stop_hook()
		is_grounded = is_on_floor()
		is_walled = is_on_wall()
		hook.reset()
		for i in get_slide_count():
			collision = get_slide_collision(i)
			normal = collision.normal

func _on_Hook_body_entered(body):
	hook.reset()

func respawn():
	velocity = Vector2.ZERO
	position = res_pos


func _on_Hook_area_entered(area):
	hook.stop()
	hook.position = area.position
	if 'GB' in area.name:
		player_state_machine.start_grappel()
	elif 'SB' in area.name:
		player_state_machine.start_swing()
		hook.is_rotating = true


func _on_GB_body_entered(body):
	if body.name == 'Player' and player_state_machine.state == 'grappel':
		hook.reset()
		player_state_machine.stop_hook()

