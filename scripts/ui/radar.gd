extends Control

var game
var layout = []
const ORIGIN = Vector2(93,104)
const SCALE = 2.92
const GREEN = Color("7af4ca")

func setup(g):
	game = g
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for body in g.yard.get_children():
		if not body is StaticBody3D or body.position.y<0: continue
		var shape = body.get_child(0).shape
		var size2 = Vector2(3,1.28)
		if shape is BoxShape3D:
			if body.position.y-shape.size.y*.5>1.8: continue
			size2 = Vector2(shape.size.x,shape.size.z)
		if shape is CylinderShape3D: size2 = Vector2.ONE*shape.radius*2
		layout.append(Rect2(point(body.position)-size2*SCALE*.5,size2*SCALE))

func point(v):
	return ORIGIN+Vector2(v.x,v.z)*SCALE

func _draw():
	if not game or not game.operation or not game.state.has(1): return
	var op = game.operation
	draw_rect(Rect2(0,0,186,208),Color("07141cec"))
	for cell in layout: draw_rect(cell,Color("3a5059"))
	for i in 4:
		var pos = point(op.POINTS[i])
		draw_circle(pos,5.5 if i==op.stage else 3.2,GREEN if i<=op.stage else Color("94a8af"))
		if i==op.stage: draw_arc(pos,9+sin(game.elapsed*4)*2,0,TAU,24,GREEN,1.2,true)
	var origin = point(game.state[1].pos)
	var forward = Vector2.UP.rotated(-game.aim.x)
	var side = forward.orthogonal()
	draw_colored_polygon(PackedVector2Array([origin+forward*7,origin-forward*5+side*5,origin-forward*5-side*5]),Color.WHITE)
	if op.warning>0:
		var v = (point(op.source)-origin).normalized()
		draw_line(origin+v*10,origin+v*21,Color("ff8755"),3,true)
