extends CanvasLayer

func _ready():
	layer = 100
	var screen = ColorRect.new()
	screen.color = Color("091419")
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	for i in 12:
		var stripe = ColorRect.new()
		stripe.color = Color("11242b")
		stripe.position = Vector2(740+i*44,-70)
		stripe.rotation = .33
		stripe.size = Vector2(16,820)
		add_child(stripe)
	title("P B T    /    0 7",65,72,17,"85ebcf")
	title("DIQUE 07",65,380,62,"edf6f1")
	var status = title("Preparando el puerto…",68,475,19,"b6c8c9")
	var bar = ColorRect.new()
	bar.color = Color("80eccc")
	bar.position = Vector2(68,544)
	bar.size = Vector2(254,4)
	add_child(bar)
	await get_tree().process_frame
	await get_tree().process_frame
	var match_scene = load("res://main.tscn")
	status.text = "Cargando escenario y equipamiento…"
	bar.size.x = 630
	await get_tree().process_frame
	var game = match_scene.instantiate()
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	bar.size.x = 1016
	status.text = "Dique 07 preparado"
	await get_tree().process_frame
	queue_free()

func title(value,x,y,fs,color):
	var l = Label.new()
	l.text = value
	l.position = Vector2(x,y)
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",Color(color))
	add_child(l)
	return l
