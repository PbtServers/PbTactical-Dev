extends "res://scripts/network/match.gd"
var camera
var ui
var gun
var me = 1
var aim = Vector2.ZERO
var kick = 0.0
var hit = 0.0
var pain = 0.0
var last_hp = 100
var last_hits = 0
var record = 0
var args = OS.get_cmdline_user_args()
var current_life = -1
var paused = false
var shot_pending = false
var reload_pending = false
var jump_pending = false
var tone
var guns = []
var slot = 0
var sensitivity = 1.0
var low = false
var settings = ConfigFile.new()
var draw = 0.0

func save_settings():
	settings.set_value("video","low",low)
	settings.set_value("video","fps",Engine.max_fps)
	settings.set_value("video","sense",sensitivity)
	settings.save("user://settings.cfg")
	apply_window()

func apply_window():
	if DisplayServer.get_name()!="headless" and get_window().mode==Window.MODE_WINDOWED:
		get_window().size = Vector2i(960,540) if low else Vector2i(1152,648)


func _ready():
	var cfg = ConfigFile.new()
	if cfg.load("user://practice.cfg")==OK: record = cfg.get_value("practice","best",0)
	add_child(yard)
	if "--server" in args:
		multiplayer.peer_connected.connect(joined)
		multiplayer.peer_disconnected.connect(departed)
		start("server")
		return
	settings.load("user://settings.cfg")
	low = settings.get_value("video","low",false)
	Engine.max_fps = settings.get_value("video","fps",60)
	sensitivity = settings.get_value("video","sense",1.0)
	if "--portatil" in args:
		low = true
		Engine.max_fps = 30
	apply_window()
	camera = Camera3D.new()
	tone = AudioStreamPlayer.new()
	ui = preload("res://scripts/ui/hud.gd").new()
	add_child(camera)
	guns = [yard.rifle(camera),yard.secondary(camera,false),yard.secondary(camera,true)]
	for item in guns: item.hide()
	gun = guns[0]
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
	if "--join" in args: start("client")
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
			if kind=="server":
				printerr("Puerto ocupado")
				get_tree().quit(1)
				return
			leave("Revisa la dirección o el puerto")
			return
		multiplayer.multiplayer_peer = peer
		if kind == "client":
			ui.notice.text = "Conectando…   Esc para cancelar"
			return
		if kind == "host": spawn(1)
		print("SERVER READY ",PORT)
		if kind=="server": return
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
	rounds = Rounds.new()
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

func _input(e):
	if mode=="server": return
	if e.is_action_pressed("ui_cancel"):
		if mode == "": get_tree().quit()
		elif ui.menu.visible: leave()
		elif mode != "server":
			paused = !paused
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_F3:
			Engine.max_fps = 30 if Engine.max_fps==60 else 60
			save_settings()
			ui.update_options()
		if e.keycode == KEY_F11:
			var w = get_window()
			w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		if paused and e.keycode == KEY_M: leave()
		if paused or mode == "": return
		if e.keycode in [KEY_1,KEY_2,KEY_3]: slot = e.keycode-KEY_1
		if e.keycode == KEY_R: reload_pending = true
		if e.keycode == KEY_SPACE: jump_pending = true
	if paused or mode == "" or ui.menu.visible: return
	if e is InputEventMouseMotion:
		aim -= sensitivity*e.relative * (0.0014 if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) else 0.0023)
		aim.y = clampf(aim.y,-1.45,1.45)
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		shot_pending = true

func _physics_process(dt):
	if mode == "": return
	elapsed += dt
	if state.has(me) and mode != "server":
		var s = state[me]
		if s.life != current_life:
			current_life = s.life
			aim = s.angle
			slot = 0
			last_shots = s.shots
		var vec = Vector2.ZERO
		var flags = 0
		if not paused:
			vec = Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).limit_length()
			if shot_pending or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): flags |= 1
			if reload_pending: flags |= 2
			if jump_pending: flags |= 4
			if Input.is_key_pressed(KEY_SHIFT): flags |= 8
			if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): flags |= 16
		flags |= slot<<5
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
	else: rounds.tick(self,dt)
	if mode=="practice" or rounds.phase=="juego":
		for id in actors: step(id,dt)
	if mode in ["server","host"] and Engine.get_physics_frames()%3==0 and multiplayer.get_peers().size()>0:
		for peer_id in multiplayer.get_peers():
			var peer = multiplayer.multiplayer_peer.get_peer(peer_id)
			if peer and peer.get_state()==ENetPacketPeer.STATE_CONNECTED:
				snapshot.rpc_id(peer_id,state,clock,rounds.phase,rounds.scores,rounds.winner,rounds.number)

var last_shots = 0
func _process(dt):
	if mode=="server": return
	gun.visible = false
	if not state.has(me) or mode=="server":
		ui.overlay.hide()
		return
	ui.overlay.show()
	for id in actors:
		if mode=="client": actors[id].position = actors[id].position.lerp(state[id].pos,1.0-exp(-38*dt))
		actors[id].visible = id != me and state[id].hp>0
	var s = state[me]
	var spec = Arsenal.ITEMS[s.weapon]
	if gun!=guns[s.weapon]:
		gun = guns[s.weapon]
		draw = 1.0
	draw = maxf(0,draw-dt*4.5)
	if last_shots<s.shots:
		tone.pitch_scale = [1.0,1.35,0.42][s.weapon]
		tone.play()
		kick = 1.0
		aim.y = minf(1.45,aim.y+spec.kick)
	if s.hits>last_hits: hit = 0.15
	if s.hp<last_hp: pain = 0.3
	last_shots = s.shots
	last_hp = s.hp
	last_hits = s.hits
	kick = maxf(0,kick-dt*9)
	hit = maxf(0,hit-dt)
	pain = maxf(0,pain-dt)
	camera.position = actors[me].position+EYE
	camera.rotation = Vector3(aim.y,aim.x,0)
	var ads = s.weapon!=2 and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	camera.fov = move_toward(camera.fov,55 if ads else 76,dt*165)
	gun.visible = s.hp>0
	gun.position = Vector3(0 if ads else 0.24,-0.16 if ads else -0.22,-0.52+kick*0.055)
	gun.position.y -= draw*0.25
	gun.rotation.x = kick*0.05-0.65*sin(PI*s.reload/maxf(0.1,spec.time))
	if s.weapon==2:
		gun.rotation.x = 0.2-kick*1.25
		gun.rotation.z = 0.15+kick*0.7
		gun.position.x -= kick*0.24
	ui.refresh(s)
