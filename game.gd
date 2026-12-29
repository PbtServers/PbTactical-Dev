extends "res://scripts/network/match.gd"
var camera
var tour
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
var exposure_label
var exposure_tween

func change_exposure(key):
	var steps = 0 if key==KEY_F8 else yard.ev_steps+(1 if key==KEY_F7 else -1)
	yard.set_exposure(steps)
	settings.set_value("video","exposure_steps",yard.ev_steps)
	settings.save("user://settings.cfg")
	if exposure_label==null:
		var overlay = CanvasLayer.new()
		overlay.layer = 20
		add_child(overlay)
		exposure_label = Label.new()
		overlay.add_child(exposure_label)
		exposure_label.position = Vector2(26,24)
		exposure_label.add_theme_font_size_override("font_size",19)
		exposure_label.add_theme_constant_override("outline_size",6)
		exposure_label.add_theme_color_override("font_outline_color",Color("151a20"))
	exposure_label.text = "Exposición   %+.2f EV" % (yard.ev_steps/6.0)
	if exposure_tween: exposure_tween.kill()
	exposure_label.modulate.a = 1.0
	exposure_tween = create_tween()
	exposure_tween.tween_interval(1.25)
	exposure_tween.tween_property(exposure_label,"modulate:a",0.0,.22)


var harbour
var ambience = true

func save_settings():
	settings.set_value("sound","harbour",ambience)
	harbour.stream_paused = not ambience
	settings.set_value("video","low",low)
	settings.set_value("video","fps",Engine.max_fps)
	settings.set_value("video","sense",sensitivity)
	settings.save("user://settings.cfg")
	apply_window()

func apply_window():
	yard.quality(low)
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
	ambience = settings.get_value("sound","harbour",true)
	harbour = preload("res://scripts/world/harbour_audio.gd").new()
	add_child(harbour)
	harbour.stream_paused = not ambience
	difficulty = clampi(int(settings.get_value("rele","difficulty",1)),0,2)
	yard.set_exposure(int(settings.get_value("video","exposure_steps",0)))
	low = settings.get_value("video","low",false)
	Engine.max_fps = settings.get_value("video","fps",60)
	sensitivity = settings.get_value("video","sense",1.0)
	if "--portatil" in args:
		low = true
		Engine.max_fps = 30
	apply_window()
	camera = Camera3D.new()
	ui = preload("res://scripts/ui/hud.gd").new()
	add_child(camera)
	guns = [yard.equip(camera,"ar07"),yard.equip(camera,"p12"),yard.equip(camera,"baton")]
	setup_flash()
	for item in guns: item.hide()
	gun = guns[0]
	camera.position = Vector3(-12,6,17)
	camera.look_at(Vector3.ZERO)
	add_child(ui)
	ui.setup(self)
	if "--demo" in args:
		tour = preload("res://scripts/world/tour.gd").new()
		add_child(tour)
		tour.setup(self)
		return
	multiplayer.peer_connected.connect(joined)
	multiplayer.peer_disconnected.connect(departed)
	multiplayer.connection_failed.connect(func(): leave("Sin conexión al servidor"))
	multiplayer.server_disconnected.connect(func(): leave("Servidor desconectado"))
	multiplayer.connected_to_server.connect(connected)
	tone = AudioStreamPlayer.new()
	add_child(tone)
	tone.stream = shot_sound()
	tone.volume_db = -13
	show_lobby()
	if "--join" in args: start("client")
	elif "--practice" in args: begin_practice()
	elif "--operation" in args: begin_operation()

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

var difficulty = 1
var lobby
var lobby_time = 0.0
var countdown = 0.0
var launched_tour = false
var previous_fps = 60
var lobby_state = {"angle":Vector2.ZERO,"reload":0.0,"life":1,"shots":0,"weapon":0}

func show_lobby():
	if not is_instance_valid(lobby):
		lobby = yard.fighter(-101,0)
		lobby.collision_layer = 0
	lobby.position = Vector3(0,0,18)
	lobby.show()
	camera.position = Vector3(0,1.48,16.21)
	camera.look_at(Vector3(.58,1.24,18))
	camera.fov = 46
	ui.menu.show()
	ui.navigate("home")

func open_tour():
	if tour or mode!="": return
	launched_tour = true
	lobby.hide()
	previous_fps = Engine.max_fps
	tour = preload("res://scripts/world/tour.gd").new()
	add_child(tour)
	tour.setup(self)

func close_tour():
	for character in tour.cast: character.queue_free()
	tour.queue_free()
	tour = null
	launched_tour = false
	Engine.max_fps = previous_fps
	for item in guns: item.hide()
	yard.sunset(false)
	yard.sun.directional_shadow_max_distance = 54
	yard.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	apply_window()
	ui.show()
	show_lobby()

func begin_operation():
	if mode!="": return
	operation = preload("res://scripts/world/operation.gd").new()
	begin_practice()

func begin_practice():
	if mode!="": return
	start("practice")
	countdown = 3.0
	aim = state[me].angle
	camera.fov = 76
	ui.kills = 0
	ui.feedback_time = 0.0

func resume_session():
	yard.set_process(true)
	paused = false
	ui.pause_panel.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func restart_session():
	var replay = operation!=null
	leave()
	if replay: begin_operation()
	else: begin_practice()

func start(kind):
	if mode != "": return
	mode = kind
	if kind == "practice":
		kit = preload("res://scripts/world/utility.gd").new()
		kit.low = low
		yard.add_child(kit)
		spawn(1)
		if operation: operation.setup(self,difficulty)
		else:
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
	ui.kills = 0
	ui.feedback_time = 0
	if lobby: lobby.hide()
	camera.fov = 76
	ui.menu.hide()
	if mode != "server": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func leave(message=""):
	if kit:
		kit.queue_free()
		kit = null
	if operation:
		operation.marker.queue_free()
		operation = null
		yard.sunset(false)
	yard.set_process(true)
	mode = ""
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for id in actors.keys(): departed(id)
	me = 1
	rounds = Rounds.new()
	clock = 90.0
	countdown = 0.0
	elapsed = 0.0
	zoom = 0.0
	kick = 0.0
	hit = 0.0
	pain = 0.0
	ui.pause_panel.hide()
	ui.results.hide()
	ui.overlay.hide()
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
	show_lobby()
	ui.notice.text = message

func _input(e):
	if mode!="server" and e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_F6,KEY_F7,KEY_F8]:
		change_exposure(e.keycode)
		return
	if tour: return
	if viewing:
		if e.is_action_pressed("ui_cancel"): inspection(false)
		elif e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			turn -= e.relative.x*.012
		elif e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP: camera.fov = maxf(31,camera.fov-4)
			if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: camera.fov = minf(70,camera.fov+4)
		elif e is InputEventKey and e.pressed:
			if e.keycode in [KEY_1,KEY_2,KEY_3]: display_state.weapon = e.keycode-KEY_1
			if e.keycode==KEY_R and display_state.weapon!=2: display_state.reload = 1.15
		return
	if mode=="" and e is InputEventKey and e.pressed and e.keycode==KEY_F4:
		inspection(true)
		return
	if mode=="server": return
	if e.is_action_pressed("ui_cancel"):
		if mode == "":
			if ui.page!="home": ui.navigate("home")
			else: get_tree().quit()
			return
		elif mode=="practice" and clock<=0:
			leave()
			return
		elif ui.menu.visible:
			leave()
			return
		elif mode != "server":
			paused = !paused
			ui.pause_panel.visible = paused and mode=="practice"
			if mode=="practice": yard.set_process(not paused)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_F3:
			Engine.max_fps = 30 if Engine.max_fps==60 else 60
			save_settings()
			ui.update_options()
		if e.keycode == KEY_F11:
			var w = get_window()
			w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		if mode=="practice" and clock<=0:
			if e.keycode in [KEY_ENTER,KEY_KP_ENTER]: restart_session()
			return
		if paused and e.keycode == KEY_M: leave()
		if paused or mode == "": return
		if kit and countdown<=0 and e.keycode in [KEY_4,KEY_5,KEY_6,KEY_7] and state[me].hp>0 and state[me].reload<=0:
			kit.toss(camera,e.keycode-KEY_4)
		if e.keycode in [KEY_1,KEY_2,KEY_3]: slot = e.keycode-KEY_1
		if e.keycode == KEY_R: reload_pending = true
		if e.keycode == KEY_SPACE: jump_pending = true
	if paused or mode == "" or ui.menu.visible or (mode=="practice" and clock<=0): return
	if e is InputEventMouseMotion:
		aim -= sensitivity*e.relative * (0.0014 if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) else 0.0023)
		aim.y = clampf(aim.y,-1.45,1.45)
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		shot_pending = true

func _physics_process(dt):
	if mode == "": return
	if mode=="practice":
		if paused or clock<=0: return
		if countdown>0:
			current_life = state[me].life
			slot = 0
			last_shots = 0
			countdown = maxf(0,countdown-dt)
			shot_pending = false
			jump_pending = false
			reload_pending = false
			return
	if kit: kit.advance(dt,self)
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
			if (shot_pending or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) and (not kit or kit.cooldown<=.25): flags |= 1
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
	if operation:
		for id in actors:
			if state[1].hp<=0: break
			step(id,dt)
		operation.tick(self,dt,Input.is_key_pressed(KEY_E))
		return
	if mode == "practice":
		if clock>0:
			clock = maxf(0,clock-dt)
			if clock==0 and state[1].kills>record:
				record = state[1].kills
				var cfg = ConfigFile.new()
				cfg.set_value("practice","best",record)
				cfg.save("user://practice.cfg")
		if clock == 0:
			ui.finish(state[1])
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
	if tour: return
	if mode=="server": return
	if mode=="practice" and (paused or clock<=0): return
	gun.visible = false
	flash.hide()
	flame.hide()
	if viewing:
		display_actor.rotation.y = turn
		display_state.reload = maxf(0,display_state.reload-dt)
		yard.animate(display_actor,display_state,dt)
		ui.overlay.hide()
		return
	if mode=="" and lobby:
		lobby_time += dt
		lobby.rotation.y = .32+.105*sin(lobby_time*.48)
		yard.animate(lobby,lobby_state,dt)
	if not state.has(me) or mode=="server":
		ui.overlay.hide()
		return
	ui.overlay.show()
	for id in actors:
		if mode=="client": actors[id].position = actors[id].position.lerp(state[id].pos,1.0-exp(-38*dt))
		actors[id].visible = id != me and state[id].hp>0
		if actors[id].visible: yard.animate(actors[id],state[id],dt)
	var s = state[me]
	var spec = Arsenal.ITEMS[s.weapon]
	if gun!=guns[s.weapon]:
		gun = guns[s.weapon]
		draw = 1.0
	draw = maxf(0,draw-dt*4.5)
	if last_shots<s.shots:
		if operation and s.weapon!=2: operation.investigate(self,s.pos,16)
		tone.pitch_scale = [1.0,1.35,0.42][s.weapon]
		tone.play()
		kick = 1.0
		if s.weapon!=2:
			flash_time = 0.045
			yard.eject(camera.global_transform*Vector3(.145,-.097,-.43),camera.global_basis.x)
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
	var ads = s.reload<=0 and s.weapon!=2 and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	camera.fov = move_toward(camera.fov,55 if ads else 76,dt*165)
	gun.visible = s.hp>0
	zoom = move_toward(zoom,1.0 if ads else 0.0,dt*6.8)
	var pace = minf(1,actors[me].position.distance_to(previous)/maxf(dt,0.001)/5)
	previous = actors[me].position
	stride += dt*pace*10
	var bob = Vector3(sin(stride)*.009,cos(stride*2)*.007,0)*pace*(1-zoom)
	var reload_phase = s.reload/maxf(.1,spec.time)
	var drop = sin(PI*reload_phase)
	var base = Vector3(.166,-.171,-.49) if s.weapon==0 else Vector3(.128,-.143,-.487)
	var sight = Vector3(0,-.103,-.42) if s.weapon==0 else Vector3(0,-.048,-.435)
	gun.position = base.lerp(sight,zoom)+bob+Vector3(-drop*.065,-draw*.26-drop*.04,kick*.044)
	gun.rotation = Vector3(kick*.046+drop*.28,drop*.35+.105*(1-zoom),-drop*.58)
	if s.weapon==2:
		gun.rotation = Vector3(.14-kick*1.38,0,-.23+kick*.92)
		gun.position.x -= kick*.26
	var equip = smoothstep(0,1,draw)
	gun.rotation.z -= equip*.43
	gun.rotation.x += equip*.21
	gun.position.x += equip*.066
	if kit and kit.cooldown>.25:
		var throwing = sin(PI*(kit.cooldown-.25)*2)
		gun.position += Vector3(.088,-.21,.04)*throwing
		gun.rotation.x += .3*throwing
		gun.rotation.z -= .34*throwing
	if s.weapon!=2:
		preload("res://scripts/world/handling.gd").pose(gun,s.weapon,1-reload_phase,kick)
	if flash_time>0 and s.weapon!=2 and gun.visible:
		flash_time -= dt
		flame.position = gun.transform*Vector3(0,0,-.704 if s.weapon==0 else -.229)
		flame.scale = Vector3(1,1,randf_range(.8,1.65))
		flame.show()
		if flash_time<=0: yard.puff(flame.global_position,Vector3.UP*.28-camera.global_basis.z*.38,"b7bfc6")
		flash.position = flame.position+Vector3.UP*.1
		flash.visible = not low
	ui.refresh(s)

var viewing = false
var display_actor
var display_state = {"angle":Vector2.ZERO,"reload":0.0,"life":1,"shots":0,"weapon":0}
var turn = 0.55

func inspection(enable):
	viewing = enable
	ui.menu.visible = not enable
	ui.studio.visible = enable
	if enable:
		if lobby: lobby.hide()
		display_actor = yard.fighter(-99,0)
		display_actor.collision_layer = 0
		display_actor.position = Vector3(0,0,18)
		camera.position = Vector3(0,1.42,16.08)
		camera.look_at(Vector3(0,1.02,18))
		camera.fov = 59
	else:
		display_actor.queue_free()
		show_lobby()

var flash = null
var flame
var zoom = 0.0
var previous = Vector3.ZERO
var stride = 0.0
var flash_time = 0.0

func setup_flash():
	flash = OmniLight3D.new()
	camera.add_child(flash)
	flash.light_color = Color("ffb55e")
	flash.light_energy = 3
	flash.omni_range = 2.4
	flame = MeshInstance3D.new()
	camera.add_child(flame)
	var mesh = SphereMesh.new()
	mesh.radius = .036
	mesh.height = .18
	flame.mesh = mesh
	flame.rotation.x = PI/2
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffdb83")
	flame.material_override = mat
	flame.layers = 2
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.hide()
	flame.hide()
