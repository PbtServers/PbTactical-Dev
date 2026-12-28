extends Node3D
const PORT = 27807
const EYE = Vector3(0,1.58,0)
var yard = preload("res://yard.gd").new()
var camera = Camera3D.new()
var ui = preload("res://hud.gd").new()
var gun
var actors = {}
var state = {}
var commands = {}
var mode = ""
var me = 1
var aim = Vector2.ZERO
var kick = 0.0
var hit = 0.0
var pain = 0.0
var last_hp = 100
var last_hits = 0
var record = 0
var clock = 90.0
var elapsed = 0.0
var args = OS.get_cmdline_user_args()
var current_life = -1
var paused = false
var shot_pending = false
var reload_pending = false
var jump_pending = false
var tone = AudioStreamPlayer.new()

func _ready():
	var cfg = ConfigFile.new()
	if cfg.load("user://practice.cfg")==OK: record = cfg.get_value("practice","best",0)
	add_child(yard)
	add_child(camera)
	gun = yard.rifle(camera)
	camera.position = Vector3(-12,6,17)
	camera.look_at(Vector3.ZERO)
	add_child(ui)
	ui.setup(self)
	multiplayer.peer_connected.connect(joined)
	multiplayer.peer_disconnected.connect(departed)
	multiplayer.connection_failed.connect(func(): leave("Sin conexión al servidor"))
	multiplayer.server_disconnected.connect(func(): leave("Servidor desconectado"))
	multiplayer.connected_to_server.connect(connected)
	add_child(tone)
	tone.stream = shot_sound()
	tone.volume_db = -13
	if "--server" in args: start("server")
	elif "--join" in args: start("client")
	elif "--practice" in args: start("practice")

func shot_sound():
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var data = PackedByteArray()
	data.resize(7200)
	var rng = RandomNumberGenerator.new()
	for i in 3600:
		var t = i/22050.0
		var wave = rng.randf_range(-1,1)*exp(-45*t)+sin(650*t-1200*t*t)*exp(-26*t)
		data.encode_s16(i*2,int(15500*wave))
	wav.data = data
	return wav

func start(kind):
	if mode != "": return
	mode = kind
	if kind == "practice":
		spawn(1)
		for i in range(-4,0): spawn(i)
	elif kind == "client" or kind == "host" or kind == "server":
		var peer = ENetMultiplayerPeer.new()
		var err
		if kind == "client":
			err = peer.create_client(ui.address.text.strip_edges(),PORT)
		else:
			err = peer.create_server(PORT,9 if kind=="host" else 10)
		if err != OK:
			leave("Revisa la dirección o el puerto")
			return
		multiplayer.multiplayer_peer = peer
		if kind == "client":
			ui.notice.text = "Conectando…   Esc para cancelar"
			return
		if kind == "host": spawn(1)
		print("SERVER READY ",PORT)
	play()

func connected():
	me = multiplayer.get_unique_id()
	print("CONNECTED ",me)
	play()

func play():
	ui.menu.hide()
	if mode != "server": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func leave(message=""):
	mode = ""
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for id in actors.keys(): departed(id)
	me = 1
	clock = 90.0
	current_life = -1
	last_hits = 0
	last_hp = 100
	paused = false
	shot_pending = false
	reload_pending = false
	jump_pending = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	camera.position = Vector3(-12,6,17)
	camera.look_at(Vector3.ZERO)
	camera.fov = 76
	ui.menu.show()
	ui.notice.text = message

func joined(id):
	if mode in ["server","host"]:
		spawn(id)
		print("JOIN ",id)

func departed(id):
	if actors.has(id):
		actors[id].queue_free()
		actors.erase(id)
		state.erase(id)
		commands.erase(id)

func spawn(id):
	actors[id] = yard.fighter(id)
	state[id] = {"hp":100,"ammo":30,"reload":0.0,"delay":0.0,"dead":0.0,"kills":0,"hits":0,"life":0,"pos":Vector3.ZERO,"angle":Vector2.ZERO}
	respawn(id)

func respawn(id):
	var s = state[id]
	var slot = 0
	if mode != "practice":
		var best = -1.0
		for i in 10:
			var dist = INF
			for other in actors:
				if other != id: dist = minf(dist,point(i).distance_to(actors[other].position))
			if dist > best:
				best = dist
				slot = i
	s.pos = point(slot) if id>0 else Vector3(0,0.01,12+id*6)
	s.angle = Vector2(PI if slot%2 else 0.0,0)
	s.life += 1
	s.hp = 100
	s.ammo = 30
	s.dead = 0.0
	s.delay = 0.0
	s.reload = 0.0
	actors[id].position = s.pos
	actors[id].velocity = Vector3.ZERO
	actors[id].collision_layer = 1
	commands.erase(id)

func point(i):
	return Vector3([0,-7,7,-13,13][i>>1],0.01,18 if i%2==0 else -18)

func _input(e):
	if e.is_action_pressed("ui_cancel"):
		if mode == "": get_tree().quit()
		elif ui.menu.visible: leave()
		elif mode != "server":
			paused = !paused
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_F3: Engine.max_fps = 30 if Engine.max_fps == 60 else 60
		if e.keycode == KEY_F11:
			var w = get_window()
			w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		if paused and e.keycode == KEY_M: leave()
		if paused or mode == "": return
		if e.keycode == KEY_R: reload_pending = true
		if e.keycode == KEY_SPACE: jump_pending = true
	if paused or mode == "" or ui.menu.visible: return
	if e is InputEventMouseMotion:
		aim -= e.relative * (0.0014 if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) else 0.0023)
		aim.y = clampf(aim.y,-1.45,1.45)
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		shot_pending = true

@rpc("any_peer","call_remote","unreliable_ordered",1)
func submit(move:Vector2, angle:Vector2, flags:int, life:int):
	if mode not in ["server","host"]: return
	var id = multiplayer.get_remote_sender_id()
	if not state.has(id) or life != state[id].life: return
	if not move.is_finite() or not angle.is_finite(): return
	commands[id] = [move.limit_length(),Vector2(wrapf(angle.x,-PI,PI),clampf(angle.y,-1.45,1.45)),flags,elapsed]

@rpc("authority","call_remote","unreliable_ordered",2)
func snapshot(data:Dictionary, remaining:float):
	if mode != "client": return
	for id in actors.keys():
		if not data.has(id): departed(id)
	for id in data:
		if not actors.has(id): actors[id] = yard.fighter(id)
		if not state.has(id) or state[id].life!=data[id].life: actors[id].position = data[id].pos
		actors[id].rotation.y = data[id].angle.x
	state = data
	clock = remaining

func _physics_process(dt):
	if mode == "": return
	elapsed += dt
	if state.has(me) and mode != "server":
		var s = state[me]
		if s.life != current_life:
			current_life = s.life
			aim = s.angle
		var vec = Vector2.ZERO
		var flags = 0
		if not paused:
			vec = Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).limit_length()
			if shot_pending or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): flags |= 1
			if reload_pending: flags |= 2
			if jump_pending: flags |= 4
			if Input.is_key_pressed(KEY_SHIFT): flags |= 8
		shot_pending = false
		reload_pending = false
		jump_pending = false
		if mode == "client": submit.rpc_id(1,vec,aim,flags,s.life)
		else: commands[me] = [vec,aim,flags,elapsed]
	if mode == "client": return
	if mode == "practice":
		if clock>0:
			clock = maxf(0,clock-dt)
			if clock==0 and state[1].kills>record:
				record = state[1].kills
				var cfg = ConfigFile.new()
				cfg.set_value("practice","best",record)
				cfg.save("user://practice.cfg")
		if clock == 0:
			if not paused and Input.is_key_pressed(KEY_ENTER):
				leave()
				start("practice")
			return
	for id in actors:
		step(id,dt)
	if mode in ["server","host"] and Engine.get_physics_frames()%3==0 and actors.size()>0:
		snapshot.rpc(state,clock)

func step(id,dt):
	var s = state[id]
	var b = actors[id]
	if s.hp <= 0:
		s.dead -= dt
		if s.dead <= 0: respawn(id)
		return
	if id < 0:
		b.position.x = sin(elapsed*1.25+id)*[0,2.4,1.0,6.0,3.0][-id]
		if id == -1: b.position.x += 3.0
		if id == -3: b.position.x = -6+sin(elapsed)*2
		s.pos = b.position
		return
	var c = commands.get(id,[Vector2.ZERO,s.angle,0,elapsed])
	if elapsed-c[3]>0.25: c = [Vector2.ZERO,s.angle,0,elapsed]
	s.angle = c[1]
	b.rotation.y = s.angle.x
	var f = c[2]
	var v = b.basis*Vector3(c[0].x,0,c[0].y)*(2.4 if f&8 else 5.6)
	b.velocity.x = v.x
	b.velocity.z = v.z
	b.velocity.y -= 19*dt
	if f&4 and b.is_on_floor(): b.velocity.y = 6.3
	b.move_and_slide()
	s.pos = b.position
	s.delay = maxf(0,s.delay-dt)
	if s.reload>0:
		s.reload = maxf(0,s.reload-dt)
		if s.reload == 0: s.ammo = 30
	elif (f&2 or s.ammo==0) and s.ammo<30: s.reload = 1.65
	elif f&1 and s.delay<=0:
		shoot(id)

func shoot(id):
	var s = state[id]
	s.ammo -= 1
	s.delay = 0.105
	var origin = s.pos+EYE
	var dir = -Basis.from_euler(Vector3(s.angle.y,s.angle.x,0)).z
	var query = PhysicsRayQueryParameters3D.create(origin,origin+dir*90,1,[actors[id].get_rid()])
	var result = get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty() or not result.collider.has_meta("player"): return
	var target = result.collider.get_meta("player")
	var victim = state[target]
	if victim.hp <= 0: return
	s.hits += 1
	victim.hp = maxi(0,victim.hp-(100 if result.position.y-victim.pos.y>=1.5 else 34))
	if victim.hp == 0:
		s.kills += 1
		victim.dead = 1.6
		actors[target].collision_layer = 0

var last_ammo = 30
func _process(dt):
	gun.visible = false
	if not state.has(me) or mode=="server":
		ui.overlay.hide()
		return
	ui.overlay.show()
	for id in actors:
		if mode=="client": actors[id].position = actors[id].position.lerp(state[id].pos,1.0-exp(-38*dt))
		actors[id].visible = id != me and state[id].hp>0
	var s = state[me]
	if last_ammo>s.ammo:
		tone.play()
		kick = 1.0
		aim.y = minf(1.45,aim.y+0.009)
	if s.hits>last_hits: hit = 0.15
	if s.hp<last_hp: pain = 0.3
	last_ammo = s.ammo
	last_hp = s.hp
	last_hits = s.hits
	kick = maxf(0,kick-dt*9)
	hit = maxf(0,hit-dt)
	pain = maxf(0,pain-dt)
	camera.position = actors[me].position+EYE
	camera.rotation = Vector3(aim.y,aim.x,0)
	var ads = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	camera.fov = move_toward(camera.fov,55 if ads else 76,dt*165)
	gun.visible = s.hp>0
	gun.position = Vector3(0 if ads else 0.24,-0.16 if ads else -0.22,-0.52+kick*0.055)
	gun.rotation.x = kick*0.05-0.65*sin(PI*s.reload/1.65)
	ui.refresh(s)
