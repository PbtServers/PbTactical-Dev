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

func button(title,y,mode):
	var b = Button.new()
	menu.add_child(b)
	b.position = Vector2(62,y)
	b.size = Vector2(350,48)
	b.text = title
	b.add_theme_font_size_override("font_size",17)
	for key in ["normal","hover","pressed"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color("147565") if key!="normal" else Color("204a49" if mode=="practice" else "233748")
		style.border_width_left = 4
		style.border_color = MINT if mode=="practice" else Color("577289")
		b.add_theme_stylebox_override(key,style)
	b.pressed.connect(func(): game.start(mode))

func setup(g):
	game = g
	add_child(menu)
	rect(menu,0,0,474,648,INK)
	rect(menu,62,61,44,5,MINT)
	label(menu,62,78,380,70,"PbTactical",56)
	label(menu,64,154,370,23,"DIQUE 07    /    HORIZON   0.8.0-dev",15,MINT)
	button("Entrenar     /     90 segundos",214,"practice")
	button("Crear partida LAN",275,"host")
	label(menu,62,349,350,24,"DIRECCIÓN DEL ANFITRIÓN",13,MINT)
	menu.add_child(address)
	address.position = Vector2(62,380)
	address.size = Vector2(350,40)
	address.text = "127.0.0.1"
	button("Unirse a partida",433,"client")
	notice = label(menu,62,488,380,34,"",15,Color("ffb578"))
	label(menu,62,533,400,70,"WASD   Mover     ·     Mayús   Caminar\nEspacio   Saltar     ·     R   Recargar\nF3   30 / 60 FPS     ·     F11   Pantalla completa",14)
	setup_options()
	add_child(studio)
	studio.hide()
	rect(studio,0,586,1152,62,INK)
	label(studio,48,586,1080,62,"OPERADOR     /     Arrastrar para girar     ·     Rueda para acercar     ·     1 / 2 / 3   Armas     ·     R   Recargar     ·     Esc   Volver",16,MINT)
	label(menu,776,304,350,48,"F4    /    Inspeccionar operador",18,MINT)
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

var resolution = Button.new()
var frames = Button.new()
var sense
const TEAMS = ["Marea","Óxido"]

func setup_options():
	rect(menu,755,362,363,252,INK)
	label(menu,776,375,300,30,"AJUSTES   /   VÍDEO Y RATÓN",15,MINT)
	for b in [resolution,frames]:
		menu.add_child(b)
		b.size = Vector2(151,38)
		b.focus_mode = Control.FOCUS_NONE
	resolution.position = Vector2(776,418)
	frames.position = Vector2(945,418)
	resolution.pressed.connect(func():
		game.low = not game.low
		game.save_settings()
		update_options())
	frames.pressed.connect(func():
		Engine.max_fps = 30 if Engine.max_fps==60 else 60
		game.save_settings()
		update_options())
	sense = label(menu,776,470,320,26,"",16)
	var slider = HSlider.new()
	slider.min_value = 0.25
	slider.max_value = 3.0
	slider.step = 0.05
	slider.value = game.sensitivity
	slider.position = Vector2(776,503)
	slider.size = Vector2(318,28)
	menu.add_child(slider)
	slider.value_changed.connect(func(value):
		game.sensitivity = value
		game.save_settings()
		update_options())
	label(menu,776,544,320,52,"1   Fusil      2   Pistola      3   Bastón\nTab   Marcador     ·     Esc   Salir",15,MINT)
	update_options()

func update_options():
	resolution.text = "960 × 540" if game.low else "1152 × 648"
	frames.text = "%d FPS" % Engine.max_fps
	sense.text = "Sensibilidad     × %.2f" % game.sensitivity

func refresh(s):
	var r = game.rounds
	var solo = game.mode=="practice"
	var spec = game.Arsenal.ITEMS[s.weapon]
	damage.color = Color(0.8,0.12,0.08,game.pain)
	stats.text = "%03d PV   /   %02d bajas" % [s.hp,s.kills]
	ammo.text = spec.name
	if s.reload>0: ammo.text = "Recargando…"
	elif spec.cap>0: ammo.text += "   /   %02d  ·  %d" % [s.ammo,spec.cap]
	var info = "DIQUE 07" if solo else "%s    ·    R%d    ·    %d — %d" % [TEAMS[s.team],r.number,r.scores[0],r.scores[1]]
	header.text = "%s    /    %02d s    /    %d FPS" % [info,ceili(game.clock),Engine.get_frames_per_second()]
	cross.modulate = Color("ff632b") if game.hit>0 else Color.WHITE
	center.text = ""
	if game.paused: center.text = "ESC   Volver      /      M   Menú"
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
