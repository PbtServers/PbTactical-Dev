extends Node

const SECONDS = 7.0
const COUNT = 17
var index = 16
var time = 0.0
var frozen = false
var slow = false
var camera
var guns
var yard
var cast = []
var status = {"angle":Vector2.ZERO,"reload":0.0,"life":1,"shots":0,"weapon":0}
var fade
var old_mouse
var kit
var last_index = -1
var owner_game

func setup(game):
	owner_game = game
	camera = game.camera
	guns = game.guns
	yard = game.yard
	game.ui.hide()
	old_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	Engine.max_fps = 24
	if DisplayServer.get_name()!="headless":
		get_window().size = Vector2i(960,540)
	yard.quality(false)
	yard.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	yard.sun.directional_shadow_max_distance = 36
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	for i in 2:
		var actor = yard.fighter(-120-i,i)
		actor.collision_layer = 0
		actor.rotation.y = PI
		cast.append(actor)
	var layer = CanvasLayer.new()
	add_child(layer)
	fade = ColorRect.new()
	layer.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.color = Color.BLACK
	show_frame(0.0)

func _exit_tree():
	if old_mouse!=null: Input.mouse_mode = old_mouse

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				if owner_game.launched_tour: owner_game.close_tour()
				else: get_tree().quit()
			KEY_SPACE: frozen = not frozen
			KEY_C: slow = not slow
			KEY_PERIOD:
				frozen = true
				advance(1.0/24.0)
			KEY_T,KEY_G,KEY_M,KEY_B,KEY_H,KEY_P:
				index = {KEY_T:8,KEY_G:9,KEY_M:12,KEY_B:14,KEY_H:16,KEY_P:3}[e.keycode]
				last_index = -1
				time = .48
				frozen = false
				show_frame(.04)
			KEY_LEFT,KEY_RIGHT:
				index = posmod(index+(-1 if e.keycode==KEY_LEFT else 1),COUNT)
				time = 0.5
				show_frame(.04)
			KEY_F11:
				var win = get_window()
				win.mode = Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func _process(dt):
	if frozen: return
	dt = minf(dt,.15)*(.25 if slow else 1.0)
	advance(dt)

func advance(dt):
	time += dt
	if time>=SECONDS:
		index = (index+1)%COUNT
		time = 0
	show_frame(dt)

func frame_camera(pos,target,fov):
	camera.position = pos
	camera.look_at(target,Vector3.UP)
	camera.fov = fov

func show_frame(dt):
	if index!=last_index:
		if kit: kit.queue_free()
		kit = null
		if index==16:
			kit = preload("res://scripts/world/utility.gd").new()
			kit.low = owner_game.low
			add_child(kit)
			kit.burst(Vector3(.56,0,4.27),0)
			kit.burst(Vector3(4.1,0,6.1),1)
		last_index = index
	if kit:
		if time-dt<2.1 and time>=2.1: kit.burst(Vector3(2.04,0,6.83),2)
		if time-dt<4.6 and time>=4.6: kit.burst(Vector3(3.21,0,4.22),3)
		kit.advance(dt)
	yard.sunset(index>=14)
	var t = smoothstep(0.0,SECONDS,time)
	fade.color.a = 1.0-smoothstep(0.0,.38,minf(time,SECONDS-time))
	for weapon in guns: weapon.hide()
	var handling = preload("res://scripts/world/handling.gd")
	if index not in [7,9]: handling.pose(guns[0],0,0)
	handling.pose(guns[1],1,smoothstep(1.3,5.7,time) if index==3 else 0.0)
	cast[0].position = Vector3(-.75,0,-1)
	cast[0].rotation.y = PI-.22
	cast[1].position = Vector3(3.6,0,-5)
	cast[1].rotation.y = PI+.34
	cast[1].visible = index!=2
	status.weapon = 1 if index==3 else 0
	match index:
		0:
			frame_camera(Vector3(.42-t*.75,1.56,6.6-1.42*t),Vector3(-.36,1.7,-8),68)
			guns[0].show()
			guns[0].position = Vector3(.166,-.171,-.49)
			guns[0].rotation = Vector3(0,.105+sin(time)*.016,0)
		1:
			frame_camera(Vector3(-7+13*t,7.8-3.1*t,15),Vector3(0,2.4,-5),63)
		2:
			var a = lerpf(-.98,.93,t)
			frame_camera(cast[0].position+Vector3(sin(a)*1.44,1.53,cos(a)*1.44),cast[0].position+Vector3(0,1.34,0),45)
		3:
			frame_camera(Vector3(-4.3,1.48,3.8),Vector3(0,1.2,-4),57)
			guns[1].show()
			guns[1].position = Vector3(.066,-.103,-.425)
			guns[1].rotation = Vector3(.1,.18+.85*sin(PI*t),-.21)
		4:
			frame_camera(Vector3(-.18+1.6*t,.25+.75*t,10.6),Vector3(.4,2.25+3*t,-6),68)
		5:
			frame_camera(Vector3(23-13*t,17-6*t,28-4*t),Vector3(-1,1,-1),64)
		6:
			cast[0].position = Vector3(-11.74,0,6.79)
			cast[0].rotation.y = PI-.62
			frame_camera(Vector3(-14.35+t*1.7,1.32-.28*t,10.72-.88*t),Vector3(-10.8,1.22,5.88),56)
		7:
			frame_camera(Vector3(18,1.47,3),Vector3(19,1.55,16),49)
			guns[0].show()
			var phase = smoothstep(1.6,5.5,time)
			guns[0].position = Vector3(-.123,-.028+sin(phase*PI)*.107,-.71)
			guns[0].rotation = Vector3(.08,-1.04-.48*t,-.17*sin(phase*PI))
			handling.pose(guns[0],0,phase)
		8:
			cast[0].position = Vector3(10.44,0,10.05)
			cast[0].rotation.y = PI+.15
			frame_camera(Vector3(11.62-t*.91,1.54-.1*t,20.75-8.32*t),Vector3(10.62+t*.7,1.48,9.3),67)
		9:
			frame_camera(Vector3(10.8,1.48,12.4),Vector3(14,1.46,13),52)
			guns[0].show()
			var cycle = smoothstep(.85,6.1,time)
			guns[0].position = Vector3(-.093,.025+.124*sin(PI*cycle),-.592)
			guns[0].rotation = Vector3(.06,-1.47+.48*t,.19*sin(PI*t))
			handling.pose(guns[0],0,cycle)
		10:
			frame_camera(Vector3(3.2-6.4*t,1.12+.55*t,16.3),Vector3(-1,5.9,-17),62)
		11:
			cast[0].position = Vector3(-11.74,0,6.79)
			cast[0].rotation.y = PI-.46
			var a = lerpf(-.91,.37,t)
			frame_camera(cast[0].position+Vector3(sin(a)*1.59,1.52,cos(a)*1.59),cast[0].position+Vector3(0,1.41,0),37)
		12:
			var lead = cast[0]
			lead.position = Vector3(.1,0,9.3-9.6*t)
			lead.rotation.y = 0.0
			frame_camera(lead.position+Vector3(.98+.18*t,1.11,-2.92+.48*t),lead.position+Vector3(0,.92,0),46)
		13:
			frame_camera(Vector3(16.95+3.16*t,1.22+.56*t,5.32),Vector3(19,1.08,1.44),54)
		14:
			frame_camera(Vector3(2.26+2.35*t,1.24+.32*t,6.45-1.42*t),Vector3(4,1.35,3.64),51)
		15:
			frame_camera(Vector3(6-t*12,6.5+3*t,-21),Vector3(0,4,14),64)
		16:
			frame_camera(Vector3(6.7-3*t,1.56,11.38),Vector3(2.62,1.04,4.77),57)
	for actor in cast:
		if actor.visible: yard.animate(actor,status,dt)
