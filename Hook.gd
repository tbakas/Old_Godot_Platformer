extends Area2D

var direction = Vector2.ZERO
var displacement = Vector2.ZERO
var distance = 0
var is_moving = false
var is_rotating = false
var will_swing = false
var can_fire = true
const LENGTH = 12 * Global.TILE_SIZE
const SPEED = 45 * Global.TILE_SIZE
onready var player = get_node('../Player')
onready var rope = get_node('Rope')
onready var cd_timer = get_node('Cooldown')

func _ready():
	visible = false

func _physics_process(delta):
	if visible:
		displacement = position - player.position
		distance = displacement.length()
		rope.region_rect.size.y = distance
		rope.position.y = distance / 2
		rotation = displacement.angle() + PI / 2
	if is_moving:
		if distance <= LENGTH:
			position += SPEED * delta * direction
		else:
			reset()
	elif is_rotating:
		rotation = displacement.angle() + PI / 2

func fire(dir):
	position = player.position
	is_moving = true
	direction = dir
	rotation = direction.angle() + PI / 2
	visible = true
	can_fire = false
	
func stop():
	is_moving = false

func reset():
	stop()
	is_rotating = false
	visible = false
	position = Vector2(0, 800)
	can_fire = true
