extends StateMachine

var grapple_states
var dir = Vector2.ZERO
var max_y = 700
var hook_states
var hook_dir = Vector2.ZERO

func _ready():
	add_state('idle')
	add_state('jump')
	add_state('run')
	add_state('fall')
	add_state('grappel')
	add_state('swing')
	add_state('wall_jump')
	add_state('dead')
	hook_states = [states.grappel, states.swing]
	state = states.idle

# calls code for current state
func state_logic(delta):
	if state == states.grappel:
		parent.grappel()
	elif state == states.swing:
		parent.handle_move_input()
		parent.swing_movement(delta)
	elif state == states.wall_jump:
		parent.apply_gravity(delta)
		parent.apply_movement()
	elif state == states.dead:
		parent.respawn()
		set_state(states.idle)
	else:
		parent.handle_move_input()
		parent.apply_acceleration(delta)
		parent.apply_gravity(delta)
		jump_check()
		hook_check()
		parent.apply_movement()
		start_coyote_check()
	parent.flip_sprite()

func start_coyote_check():
	if parent.was_grounded and not parent.is_grounded and \
	parent.velocity.y >= 0:
		parent.coyote_timer.start()

func jump_check():
	if not parent.jump_timer.is_stopped():
		# can jump if touching the ground or a wall
		if parent.is_grounded:
			parent.jump()
			set_state(states.jump)
		elif parent.is_walled:
			parent.jump()
			set_state(states.wall_jump)

func hook_check():
	if not parent.hook_timer.is_stopped() and parent.hook.can_fire:
		parent.hook.fire(hook_dir)
		parent.hook_timer.stop()

func reset_state():
	if parent.is_grounded:
		if round(parent.velocity.x) == 0:
			parent.velocity.x = 0
			return states.idle
		else:
			return states.run
	else:
		if parent.velocity.y >= 0:
			return states.fall
		else:
			return states.jump

# sees if state should change
func get_transition(delta):
	match state:
		states.idle:
			if not parent.is_grounded:
				if parent.velocity.y < 0:
					return states.jump
				elif parent.velocity.y >= 0:
					return states.fall
			elif parent.velocity.x != 0:
				return states.run
		states.run:
			if not parent.is_grounded:
				if parent.velocity.y < 0:
					return states.jump
				elif parent.velocity.y >= 0:
					return states.fall
			elif round(parent.velocity.x) == 0:
				parent.velocity.x = 0
				return states.idle
		states.jump:
			if parent.is_grounded:
				if parent.velocity.x != 0:
					return states.run
				else:
					return states.idle
			elif parent.velocity.y >= 0:
				return states.fall
		states.fall:
			if parent.position.y > max_y:
				return states.dead
			elif parent.is_grounded:
				if parent.velocity.x != 0:
					return states.run
				else:
					return states.idle
			elif parent.velocity.y < 0:
				return states.jump
		states.grappel:
			pass
		states.swing:
			pass
		states.wall_jump:
			if parent.velocity.y >= 0 or parent.is_grounded or \
			parent.is_walled:
				return reset_state()
	return null

func enter_state(new_state, old_state):
	# state_string = states.keys()[new_state]
	match new_state:
		states.idle:
			parent.sprites.play('idle')
		states.run:
			parent.sprites.play('walk')
		states.jump:
			parent.is_jumping = true
			parent.sprites.play('jump')
		states.fall:
			parent.sprites.play('jump')
		states.grappel:
			parent.sprites.play('jump')
			parent.hook.is_rotating = false
		states.swing:
			parent.sprites.play('jump')
			parent.begun_swinging = true
		states.wall_jump:
			parent.velocity.x = parent.MOVE_SPEED * sign(parent.normal.x)


func exit_state(old_state, new_state):
	match old_state:
		states.run:
			pass
		states.idle:
			pass
		states.fall:
			parent.coyote_timer.stop()
		states.jump:
			parent.is_jumping = false
		states.swing:
			pass
		states.wall_jump:
			pass
		states.grappel:
			pass
			
func _input(event):
	if event.is_action_pressed("jump"):
		if parent.is_grounded or not \
		parent.coyote_timer.is_stopped():
			# jump immediately if able to
			parent.jump()
			set_state(states.jump)
		elif parent.is_walled:
			parent.jump()
			set_state(states.wall_jump)
		else:
			# otherwise start a timer to buffer the jump input
			parent.jump_timer.start()
	elif event.is_action_released('jump'):
		# allows the player to vary the height of the jump
		if parent.is_jumping:
			parent.velocity.y *= 0.5
	elif event.is_action_pressed('cancel'):
		if hook_states.has(state):
			set_state(reset_state())
			parent.hook.reset()
	elif event.is_action_pressed('hook'):
		if parent.hook.can_fire:
			parent.hook.fire(parent.get_local_mouse_position().normalized())
		else:
			hook_dir = parent.get_local_mouse_position().normalized()
			parent.hook_timer.start()

func start_grappel():
	set_state(states.grappel)
	
func start_swing():
	set_state(states.swing)

func stop_hook():
	set_state(reset_state())
