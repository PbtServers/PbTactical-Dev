extends CanvasLayer
var studio = Control.new()
var menu = Control.new()
var overlay = Control.new()
var address = LineEdit.new()
var notice
var game
var stats
var ammo
var header
var center
var cross
var dot
var damage
const MINT = Color("70f5d2")
const INK = Color("0d1924ed")

func rect(parent,x,y,w,h,color):
	var r = ColorRect.new()
	parent.add_child(r)
	r.position = Vector2(x,y)
	r.size = Vector2(w,h)
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func label(parent,x,y,w,h,value,fs,color=Color.WHITE):
	var l = Label.new()
	parent.add_child(l)
	l.position = Vector2(x,y)
	l.size = Vector2(w,h)
	l.text = value
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",color)
	l.add_theme_constant_override("outline_size",3)
	l.add_theme_color_override("font_outline_color",Color("07141c88"))
	return l

var pages = {}
var page = "home"
var pause_panel = Control.new()
var results = Control.new()
var summary
var best
var reload_bar
var health
var streak
var feedback_time = 0.0
var kills = 0
var focus_buttons = {}
var resolution
var frames
var sense
const TEAMS = ["Marea","Óxido"]
const MUTED = Color("abc1c6")

func action(parent,title,x,y,w,callback,primary=false):
	var b = Button.new()
	parent.add_child(b)
	b.position = Vector2(x,y)
	b.size = Vector2(w,42)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = title
	b.add_theme_font_size_override("font_size",16)
	for key in ["normal","hover","pressed","focus"]:
		var style = StyleBoxFlat.new()
		style.content_margin_left = 18
		style.bg_color = Color("142931ee") if not primary else Color("75e8c8")
		if key=="hover": style.bg_color = Color("315059") if not primary else Color("b0ffe7")
		if key=="pressed": style.bg_color = Color("39636a") if not primary else Color("52c6ad")
		style.border_width_left = 3
		style.border_color = MINT if key!="normal" else Color("42616b")
		if key=="focus":
			style.bg_color = Color.TRANSPARENT
			style.set_border_width_all(2)
			style.border_color = Color.WHITE
		b.add_theme_stylebox_override(key,style)
		b.add_theme_color_override("font_"+key+"_color",Color("08181c") if primary else Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color",Color("08181c") if primary else Color.WHITE)
	b.add_theme_color_override("font_color",Color("08181c") if primary else Color.WHITE)
	b.pressed.connect(callback)
	return b

func section(key,title):
	var p = Control.new()
	menu.add_child(p)
	pages[key] = p
	label(p,63,181,390,34,title,15,MINT)
	return p

func navigate(key):
	page = key
	for k in pages: pages[k].visible = k==key
	if focus_buttons.has(key) and menu.visible: focus_buttons[key].grab_focus()
	notice.text = ""
	best.text = "RÉCORD LOCAL     %02d   /   90 S" % game.record

func setup(g):
	game = g
	add_child(menu)
	rect(menu,0,0,1152,648,Color("07141c24"))
	rect(menu,0,0,496,648,Color("09161cf7"))
	rect(menu,64,52,48,5,MINT)
	label(menu,63,66,410,70,"PbTactical",54)
	label(menu,65,136,380,24,"DIQUE 07    /    0.10.0-dev",14,MUTED)
	notice = label(menu,64,555,416,30,"",14,Color("ffb578"))
	best = label(menu,64,593,395,28,"",14,MUTED)
	label(menu,747,589,390,27,"MAREA    /    OPERADOR   01",16,Color.WHITE)
	var home = section("home","BASE    /    ENTRENAMIENTO INDIVIDUAL")
	focus_buttons.home = action(home,"ENTRENAR                             90 S",64,227,368,game.begin_practice,true)
	action(home,"Inspeccionar operador     ·     F4",64,280,368,func(): game.inspection(true))
	action(home,"Recorrido cinematográfico",64,333,368,game.open_tour)
	action(home,"Ajustes y controles",64,386,368,navigate.bind("options"))
	action(home,"Red local",64,439,368,navigate.bind("lan"))
	action(home,"Salir",64,492,368,func(): get_tree().quit())
	var lan = section("lan","RED LOCAL    /    PUERTO 27807")
	focus_buttons.lan = action(lan,"Crear partida LAN",64,230,368,game.start.bind("host"),true)
	label(lan,64,293,360,26,"Dirección del anfitrión",15,MUTED)
	lan.add_child(address)
	address.position = Vector2(64,326)
	address.size = Vector2(368,40)
	address.text = "127.0.0.1"
	action(lan,"Unirse a partida",64,383,368,game.start.bind("client"))
	action(lan,"Volver",64,492,368,navigate.bind("home"))
	var opt = section("options","AJUSTES    /    VÍDEO Y RATÓN")
	resolution = action(opt,"",64,223,178,toggle_resolution)
	focus_buttons.options = resolution
	frames = action(opt,"",254,223,178,toggle_frames)
	sense = label(opt,64,276,360,27,"",15,MUTED)
	var slider = HSlider.new()
	slider.min_value = .25
	slider.max_value = 3
	slider.step = .05
	slider.value = game.sensitivity
	slider.position = Vector2(64,311)
	slider.size = Vector2(368,24)
	opt.add_child(slider)
	slider.value_changed.connect(func(value):
		game.sensitivity = value
		game.save_settings()
		update_options())
	label(opt,64,345,404,128,"WASD   Mover    ·    Mayús   Caminar\nEspacio   Saltar    ·    R   Recargar\n1 / 2 / 3   Armas    ·    Tab   Marcador\nF6 / F7   Exposición    ·    F8   Restablecer\nF11   Pantalla completa",15,MUTED)
	action(opt,"Volver",64,492,368,navigate.bind("home"))
	update_options()
	navigate("home")
	add_child(studio)
	studio.hide()
	rect(studio,0,586,1152,62,INK)
	label(studio,48,586,1080,62,"OPERADOR     /     Arrastrar para girar     ·     Rueda para acercar     ·     1 / 2 / 3   Armas     ·     R   Recargar     ·     Esc   Volver",16,MINT)
	add_child(overlay)
	damage = rect(overlay,0,0,1152,648,Color.TRANSPARENT)
	rect(overlay,28,558,242,62,INK)
	rect(overlay,28,558,5,62,MINT)
	stats = label(overlay,48,558,216,62,"",21)
	rect(overlay,896,558,228,62,INK)
	ammo = label(overlay,913,558,205,62,"",21)
	rect(overlay,353,20,446,42,INK)
	header = label(overlay,353,20,446,42,"",16,MINT)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dot = rect(overlay,574,322,4,4,Color("ff4937"))
	cross = Control.new()
	overlay.add_child(cross)
	for p in [-1,1]:
		rect(cross,575,323+p*9-3,2,7,Color.WHITE)
		rect(cross,575+p*9-3,323,7,2,Color.WHITE)
	center = label(overlay,0,78,1152,490,"",29)
	center.add_theme_font_size_override("font_size",25)
	center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_theme_constant_override("outline_size",8)

	overlay.hide()
	health = rect(overlay,32,617,238,3,MINT)
	reload_bar = rect(overlay,896,617,228,3,MINT)
	streak = label(overlay,424,380,304,33,"",16,MINT)
	streak.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for panel in [pause_panel,results]:
		add_child(panel)
		panel.hide()
		rect(panel,0,0,1152,648,Color("040d15b8"))
		rect(panel,344,112,464,427,INK)
		rect(panel,344,112,464,4,MINT)
	label(pause_panel,392,157,370,54,"Sesión en pausa",32)
	action(pause_panel,"Reanudar",392,257,368,game.resume_session,true)
	action(pause_panel,"Reiniciar entrenamiento",392,316,368,game.restart_session)
	action(pause_panel,"Volver al menú",392,375,368,game.leave)
	label(pause_panel,392,449,368,30,"ESC   Reanudar      /      M   Menú",14,MUTED)
	label(results,392,155,370,48,"Fin de sesión",33)
	summary = label(results,392,219,394,124,"",18,MUTED)
	action(results,"Repetir     ·     Enter",392,370,368,game.restart_session,true)
	action(results,"Volver al menú",392,426,368,game.leave)

func toggle_resolution():
	game.low = not game.low
	game.save_settings()
	update_options()

func toggle_frames():
	Engine.max_fps = 30 if Engine.max_fps==60 else 60
	game.save_settings()
	update_options()

func finish(s):
	overlay.hide()
	results.show()
	summary.text = "%02d bajas      /      %02d impactos\n%d ataques     ·     %.1f %% de acierto\nRécord local     %d bajas" % [s.kills,s.hits,s.shots,100.0*s.hits/maxi(1,s.shots),game.record]
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func update_options():
	resolution.text = "960 × 540" if game.low else "1152 × 648"
	frames.text = "%d FPS" % Engine.max_fps
	sense.text = "Sensibilidad     × %.2f" % game.sensitivity

func refresh(s):
	var r = game.rounds
	var solo = game.mode=="practice"
	var spec = game.Arsenal.ITEMS[s.weapon]
	health.size.x = 238*clampf(s.hp/100.0,0,1)
	health.color = MINT if s.hp>30 else Color("ff7559")
	reload_bar.visible = spec.cap>0
	reload_bar.size.x = 228*(1.0-s.reload/maxf(.1,spec.time) if s.reload>0 else float(s.ammo)/maxi(1,spec.cap))
	reload_bar.color = Color("ffb36b") if s.ammo<=5 else MINT
	if s.kills>kills: feedback_time = .85
	kills = s.kills
	feedback_time = maxf(0,feedback_time-get_process_delta_time())
	streak.text = "BAJA CONFIRMADA    +1" if feedback_time>0 else ""
	streak.modulate.a = minf(1,feedback_time*5)
	damage.color = Color(0.8,0.12,0.08,game.pain)
	stats.text = "%03d PV   /   %02d bajas" % [s.hp,s.kills]
	ammo.text = spec.name
	if s.reload>0: ammo.text = "Recargando…"
	elif spec.cap>0: ammo.text += "   /   %02d  ·  %d" % [s.ammo,spec.cap]
	var info = "DIQUE 07" if solo else "%s    ·    R%d    ·    %d — %d" % [TEAMS[s.team],r.number,r.scores[0],r.scores[1]]
	header.text = "%s    /    %02d s    /    %d FPS" % [info,ceili(game.clock),Engine.get_frames_per_second()]
	cross.modulate = Color("ff632b") if game.hit>0 else Color.WHITE
	center.text = ""
	if game.countdown>0: center.text = "PREPÁRATE\n%d" % ceili(game.countdown)
	elif game.paused: center.text = "ESC   Volver      /      M   Menú"
	elif solo and game.clock<=0: center.text = "%d bajas    ·    %d impactos\nRécord local    %d\nEnter para repetir" % [s.kills,s.hits,game.record]
	elif Input.is_key_pressed(KEY_TAB):
		center.text = "MAREA   %d    /    %d   ÓXIDO" % r.scores if not solo else "ENTRENAMIENTO"
		var rank = game.state.keys()
		rank.sort_custom(func(a,b): return game.state[a].kills>game.state[b].kills)
		for id in rank:
			var p = game.state[id]
			if id>0: center.text += "\n%s  ·  %s  ·  %d bajas" % [TEAMS[p.team],"Tú" if id==game.me else str(id),p.kills]
	elif not solo:
		match r.phase:
			"espera": center.text = "Esperando al equipo rival…"
			"inicio": center.text = "%s   /   Ronda %d en %d" % [TEAMS[s.team],r.number,ceili(game.clock)]
			"fin","victoria":
				center.text = "Empate" if r.winner<0 else "%s gana la %s" % [TEAMS[r.winner],"partida" if r.phase=="victoria" else "ronda"]
			"juego":
				if s.hp<=0: center.text = "Entras en la próxima ronda"
	dot.visible = center.text=="" and game.zoom>.92 and s.weapon==0
	cross.visible = center.text=="" and not dot.visible
