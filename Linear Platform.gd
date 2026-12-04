extends KinematicBody2D

const A = 7 * Global.TILE_SIZE
var dir = Vector2(1, 0).normalized()
var period = 6
var omega = 2 * PI / period
var origin
var theta = 0
var translation = Vector2.ZERO

# Called when the node enters the scene tree for the first time.
func _ready():
	origin = position

func _physics_process(delta):
	theta += omega * delta
	theta = wrapf(theta, 0,  2 * PI)
	translation = parametrized_position(theta)
	position = origin + translation

func parametrized_position(t):
	return A * sin(t) * dir
