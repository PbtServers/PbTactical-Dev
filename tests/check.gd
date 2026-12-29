extends SceneTree
var failures = 0
func verify(ok, msg):
	if not ok:
		printerr("FALLO: ",msg)
		failures += 1

func _initialize():
	call_deferred("run")

func run():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	var default_light = g.yard.environment.tonemap_exposure
	g.yard.set_exposure(-8)
	verify(g.yard.ev_steps==-6 and is_equal_approx(g.yard.environment.tonemap_exposure,default_light*.5),"exposición mínima")
	g.yard.set_exposure(8)
	verify(g.yard.ev_steps==6 and is_equal_approx(g.yard.environment.tonemap_exposure,default_light*2.0),"exposición máxima")
	g.yard.set_exposure(0)
	if OS.get_environment("PBT_CHECK_VIDEO")=="1":
		g.change_exposure(KEY_F6)
		verify(g.yard.ev_steps==-1,"bajar exposición")
		g.change_exposure(KEY_F7)
		verify(g.yard.ev_steps==0,"subir exposición")
		g.change_exposure(KEY_F7)
		g.change_exposure(KEY_F8)
		verify(g.yard.ev_steps==0,"restaurar exposición")
	verify(g.yard.environment.sky.sky_material.sky_cover!=null,"nubes")
	verify(g.ui.pages.home.visible and g.lobby.visible,"base")
	g.ui.navigate("options")
	verify(g.ui.pages.options.visible and not g.ui.pages.home.visible,"ajustes")
	g.ui.navigate("home")
	g.open_tour()
	verify(g.tour!=null and not g.ui.visible,"demo desde menú")
	g.close_tour()
	await process_frame
	verify(g.tour==null and g.ui.menu.visible,"volver de demo")
	g.begin_practice()
	g._physics_process(.25)
	verify(g.clock==90 and g.countdown>0,"cuenta atrás")
	g.countdown = 0
	var key = InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	g._input(key)
	g._physics_process(.5)
	verify(g.paused and g.clock==90 and g.ui.pause_panel.visible,"pausa real")
	g.resume_session()
	g.clock = .01
	g._physics_process(.05)
	verify(g.ui.results.visible and not g.ui.overlay.visible,"resultados")
	g.restart_session()
	verify(g.clock==90 and not g.ui.results.visible,"reinicio")
	g.leave()
	await process_frame
	g.inspection(true)
	g._process(.016)
	var actor = g.display_actor
	var rig = actor.get_meta("skeleton")
	verify(actor.get_meta("rig").get_node("ForeL").get_aabb().end.y<1.46,"equipo facial separado del brazo")
	verify(rig.get_bone_count()==12,"esqueleto")
	for i in 3:
		g.display_state.weapon = i
		g._process(.016)
		for j in 3:
			for hand in rig.gloves[j]: verify(hand.visible==(i==j),"guante correcto")
		for j in 3: verify(rig.items[j].visible==(i==j),"arma visible")
	actor.position.x += .2
	g._process(.05)
	verify(rig.get_bone_pose_rotation(2)!=Quaternion.IDENTITY,"movimiento")
	# At constant walking speed the planted boot stays in world space.
	var last = Vector3.ZERO
	var planted = 0
	actor.rotation.y = 0
	for tick in 72:
		actor.position.z -= .063
		rig.animate_pose(actor,g.display_state,1.0/24)
		var boot = actor.position+rig.nodes[4].transform*rig.offsets[4]
		verify(boot.is_finite() and boot.y>=.149,"altura del tobillo")
		if tick>24 and rig.phase>.1 and rig.phase<.48:
			verify(last.distance_to(boot)<.004,"pie apoyado estable")
			planted += 1
		last = boot
	verify(planted>10,"ciclos de apoyo")
	g.inspection(false)
	g.start("practice")
	await physics_frame
	await physics_frame
	var p = g.state[1]
	verify(g.state.size()==5,"entrenamiento")
	verify(g.yard.dock.has_node("Pavement"),"superficie de Dique 07")
	verify(g.yard.probe.box_projection,"sonda de entorno")
	g.yard.quality(false)
	verify(g.yard.sun.shadow_enabled and g.yard.probe.visible,"sol y reflejos")
	verify(g.guns[0].has_node("Magazine"),"modelo AR")
	verify(g.actors[-1].get_meta("rig").has_node("Body"),"operador")
	g.yard.impact(Vector3.ZERO,Vector3.UP)
	verify(g.yard.marks.size()==1,"impacto")
	verify(g.yard.haze.size()==1,"polvo")
	var handling = preload("res://scripts/world/handling.gd")
	for side in [-1,1]:
		for load_point in [Vector3(18,2,1.45),Vector3(-8,2,16),Vector3(20,2,1.45),Vector3(-10,2,16)]:
			var start = Vector3(side*load_point.x,2,side*load_point.z)
			var query = PhysicsRayQueryParameters3D.create(start,start-Vector3.UP*2,1)
			var cargo = g.get_world_3d().direct_space_state.intersect_ray(query)
			verify(not cargo.is_empty() and cargo.position.y>1.0,"colisión de carga")
		var center = Vector3(11*side,1.58,13*side)
		var space = g.get_world_3d().direct_space_state
		var sweep = PhysicsShapeQueryParameters3D.new()
		sweep.shape = CapsuleShape3D.new()
		sweep.shape.height = 1.8
		sweep.shape.radius = .36
		sweep.transform = Transform3D(Basis.IDENTITY,center+Vector3(0,-.63,4.24))
		sweep.motion = Vector3.FORWARD*8.48
		verify(space.cast_motion(sweep)[0]>.999,"paso completo por el taller")
		for axis in [Vector3.RIGHT,Vector3.FORWARD]:
			var ray = PhysicsRayQueryParameters3D.create(center-axis*4,center+axis*4,1)
			verify(space.intersect_ray(ray).is_empty(),"paso y ventanas")
		var roof = space.intersect_ray(PhysicsRayQueryParameters3D.create(center,center+Vector3.UP*4,1))
		verify(not roof.is_empty() and absf(roof.position.y-3.7)<.02,"techo")
	for weapon in 2:
		var gun = g.guns[weapon]
		for frame in 61:
			handling.pose(gun,weapon,frame/60.0)
			for i in 5:
				var hinge = Vector3(.024,-.059,-.203-i*.025) if weapon==0 else Vector3(-.014,-.105-i*.019,-.002)
				if i==4: hinge = Vector3(-.053,.011,-.212) if weapon==0 else Vector3(-.055,-.068,.028)
				var knuckle = gun.get_node("Digit"+str(i)).transform*hinge
				var tip = gun.get_node("Tip"+str(i)).transform*hinge
				verify(knuckle.distance_to(tip)<.00001,"articulación continua")
		handling.pose(gun,weapon,.15)
		for i in 5:
			verify(not gun.get_node("Tip"+str(i)).basis.is_equal_approx(gun.get_node("Digit"+str(i)).basis),"flexión de la punta")
			verify(not gun.get_node("Digit"+str(i)).basis.is_equal_approx(gun.get_node("Support").basis),"dedo en apertura")
		handling.pose(gun,weapon,1)
		for i in 5:
			verify(gun.get_node("Tip"+str(i)).transform.is_equal_approx(Transform3D.IDENTITY),"retorno de la punta")
			verify(gun.get_node("Digit"+str(i)).transform.is_equal_approx(Transform3D.IDENTITY),"retorno de dedo")
	handling.pose(g.guns[0],0,.5)
	verify(g.guns[0].get_node("Magazine").position.y<-.2,"extracción")
	handling.pose(g.guns[0],0,1.0)
	verify(g.guns[0].get_node("Support").position.is_zero_approx(),"retorno de la mano")
	for i in 10:
		var pos = g.point(i)
		var ray = PhysicsRayQueryParameters3D.create(pos+Vector3.UP*2,pos-Vector3.UP,1,[g.actors[1].get_rid()])
		var hit = g.get_world_3d().direct_space_state.intersect_ray(ray)
		verify(not hit.is_empty() and absf(hit.position.y)<.01,"suelo de salida")
	g.yard.quality(true)
	verify(not g.yard.sun.shadow_enabled,"perfil portátil")
	g.commands[1] = [Vector2.ZERO,Vector2.ZERO,33,g.elapsed]
	g.step(1,0.016)
	verify(p.weapon==1,"pistola")
	g.step(1,0.3)
	verify(p.ammo==11,"disparo")
	g.commands[1][2]=34
	g.step(1,0.01)
	verify(p.reload>0,"recarga")
	g.commands[1][2]=64
	g.step(1,0.01)
	verify(p.reload==0 and p.weapon==2,"cancelación")
	g.commands[1][2]=32
	g.step(1,0.01)
	verify(p.ammo==11,"cargador independiente")
	g.leave()
	g.begin_operation()
	var op = g.operation
	verify(op!=null and g.state.size()==8 and g.yard.dusk,"operación preparada")
	g.countdown = 0.0
	for i in 4:
		var origin = g.state[1].pos if i==0 else op.POINTS[i-1]
		var path = op.grid.get_id_path(op.cell(origin),op.cell(op.POINTS[i]))
		verify(path.size()>1,"ruta de misión %d" % i)
	for guard_pos in op.GUARDS:
		verify(not op.grid.is_point_solid(op.cell(guard_pos)),"inicio de guardia")
	var start = Vector3(0,0,26)
	var end = Vector3(0,0,20)
	g.actors[1].position = start
	g.actors[-1].position = end
	g.state[1].pos = start
	g.state[-1].pos = end
	await physics_frame
	verify(op.visible_to(g,-1),"línea de visión abierta")
	g.kit.burst(Vector3(0,0,23),0)
	g.kit.advance(.6)
	verify(not op.visible_to(g,-1),"humo corta la visión")
	g.kit.advance(10)
	verify(op.visible_to(g,-1),"disipación del humo")
	g.kit.burst(Vector3(0,0,22),3,g)
	verify(op.minds[-1].blind>0,"cegadora sobre guardia")
	op.think(g,-1,.05)
	verify(not op.minds[-1].seen and op.minds[-1].lock==0,"pérdida de puntería")
	g.kit.burst(Vector3(0,0,18),2,g)
	verify(g.state[-1].hp<100 and g.state[1].hp==100,"fragmentación y radio")
	g.kit.burst(start,1)
	var hp = g.state[1].hp
	g.kit.advance(.3,g)
	verify(g.state[1].hp<hp,"daño de zona")
	g.kit.burst(start,0)
	verify(g.kit.fields.size()==1 and g.kit.fields[0].kind==0,"extinción")
	g.kit.advance(11)
	g.kit.toss(g.camera,0)
	g.kit.toss(g.camera,1)
	verify(g.kit.charges==[1,2,1,1],"consumo y enfriamiento")
	for t in 140: g.kit.advance(1.0/60,g)
	verify(g.kit.fields.size()==1 and g.kit.airborne.is_empty(),"lanzamiento y contacto")
	g.state[1].pos = op.POINTS[0]
	op.tick(g,.5,true)
	op.tick(g,.2,false)
	verify(op.stage==0 and op.hold==0,"interacción interrumpida")
	op.time_best = .01
	for i in 4:
		g.state[1].pos = op.POINTS[i]
		op.tick(g,2.1,i<3)
		verify(op.stage==i+1,"avance de estación")
	verify(g.ui.results.visible and op.result=="Extracción completa","victoria")
	g.restart_session()
	g.operation.tick(g,999,false)
	verify(g.operation.result=="Tiempo agotado","derrota por tiempo")
	g.restart_session()
	g.state[1].hp = 0
	g.operation.tick(g,.02,false)
	verify(g.operation.result=="Has caído","derrota por salud")
	g.leave()
	await process_frame
	verify(not g.yard.dusk and g.operation==null and g.kit==null,"restauración del menú")
	g.mode = "host"
	for id in range(1,11): g.spawn(id)
	var r = g.rounds
	verify(r.counts(g.state)==[5,5],"capacidad")
	r.tick(g,0.1)
	verify(r.phase=="inicio","cuenta atrás")
	r.tick(g,3.1)
	verify(r.phase=="juego","inicio")
	r.tick(g,90.1)
	verify(r.phase=="fin" and r.scores==[0,0],"empate")
	for i in 5:
		r.tick(g,3.1)
		r.tick(g,3.1)
		for player in g.state.values():
			if player.team==1: player.hp=0
		r.tick(g,0.1)
		verify(r.scores[0]==i+1,"puntuación")
	verify(r.phase=="victoria","victoria")
	r.tick(g,6.1)
	verify(r.scores==[0,0] and r.number==1,"reinicio")
	g.leave()
	await process_frame
	print("CHECKS ",failures)
	quit(int(failures>0))
