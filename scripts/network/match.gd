extends Node3D
const Arsenal = preload("res://scripts/combat/arsenal.gd")
const Rounds = preload("res://scripts/network/rounds.gd")
var rounds = Rounds.new()
const PORT = 27807
const EYE = Vector3(0,1.58,0)
var yard = preload("res://scripts/world/yard.gd").new()

var actors = {}
var state = {}
var commands = {}
var mode = ""
var kit
var operation

var clock = 90.0
var elapsed = 0.0

func joined(id):
	if mode in ["server","host"]:
		spawn(id)
		print("JOIN ",id)

func departed(id):
	if actors.has(id):
		actors[id].collision_layer = 0
		actors[id].queue_free()
		actors.erase(id)
		state.erase(id)
		commands.erase(id)

func spawn(id):
	var sizes = rounds.counts(state)
	var team = int(sizes[0]>sizes[1]) if mode!="practice" else int(id<0)
	var occupied = []
	for p in state.values(): occupied.append(p.slot)
	var point_id = team
	while occupied.has(point_id): point_id += 2
	actors[id] = yard.fighter(id,team)
	state[id] = {"team":team,"slot":point_id,"shots":0,"hp":100,"ammo":30,"reload":0.0,"delay":0.0,"dead":0.0,"kills":0,"hits":0,"life":0,"pos":Vector3.ZERO,"angle":Vector2.ZERO}
	respawn(id)
	if rounds.phase in ["juego","fin","victoria"]:
		state[id].hp = 0
		actors[id].collision_layer = 0

func respawn(id):
	var s = state[id]
	var slot = s.slot
	s.weapon = 0
	s.mags = [30,12,0]
	s.heat = 0.0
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
	return Vector3([0,-7,7,-13,13][i>>1],0.01,28.5 if i%2==0 else -28.5)


@rpc("any_peer","call_remote","unreliable_ordered",1)
func submit(move:Vector2, angle:Vector2, flags:int, life:int):
	if mode not in ["server","host"]: return
	var id = multiplayer.get_remote_sender_id()
	if not state.has(id) or life != state[id].life: return
	if not move.is_finite() or not angle.is_finite(): return
	commands[id] = [move.limit_length(),Vector2(wrapf(angle.x,-PI,PI),clampf(angle.y,-1.45,1.45)),flags,elapsed]

@rpc("authority","call_remote","unreliable_ordered",2)
func snapshot(data:Dictionary, remaining:float,phase:String,points:Array,winner:int,number:int):
	if mode != "client": return
	for id in actors.keys():
		if not data.has(id): departed(id)
	for id in data:
		if not actors.has(id): actors[id] = yard.fighter(id,data[id].team)
		if not state.has(id) or state[id].life!=data[id].life: actors[id].position = data[id].pos
		actors[id].rotation.y = data[id].angle.x
	if rounds.phase!="juego" and phase=="juego": print("LIVE ",number," ",data.size())
	rounds.phase = phase
	rounds.scores = points
	rounds.winner = winner
	rounds.number = number
	state = data
	clock = remaining


func step(id,dt):
	var s = state[id]
	var b = actors[id]
	if operation:
		if s.hp<=0: return
		if id<0:
			operation.think(self,id,dt)
			return
	if s.hp <= 0:
		if mode!="practice": return
		s.dead -= dt
		if s.dead <= 0: respawn(id)
		return
	if id < 0:
		b.position.x = sin(elapsed*1.25+id)*[0,2.4,1.0,6.0,3.0][-id]
		if id == -1: b.position.x += 3.0
		if id == -3: b.position.x = -6+sin(elapsed)*2
		s.pos = b.position
		return
	var c = commands.get(id,[Vector2.ZERO,s.angle,s.weapon<<5,elapsed])
	if elapsed-c[3]>0.25: c = [Vector2.ZERO,s.angle,s.weapon<<5,elapsed]
	s.angle = c[1]
	b.rotation.y = s.angle.x
	var f = c[2]
	var v = b.basis*Vector3(c[0].x,0,c[0].y)*(2.4 if f&24 else 5.6)
	var accel = dt*(42 if b.is_on_floor() else 12)
	b.velocity.x = move_toward(b.velocity.x,v.x,accel)
	b.velocity.z = move_toward(b.velocity.z,v.z,accel)
	b.velocity.y -= 19*dt
	if f&4 and b.is_on_floor(): b.velocity.y = 6.3
	b.move_and_slide()
	s.pos = b.position
	s.delay = maxf(0,s.delay-dt)
	s.heat = maxf(0,s.heat-dt*3)
	var choice = (f>>5)&3
	if choice!=s.weapon and choice<3:
		s.mags[s.weapon] = s.ammo
		s.weapon = choice
		s.ammo = s.mags[choice]
		s.delay = maxf(0.24,s.delay)
		s.reload = 0.0
	var spec = Arsenal.ITEMS[s.weapon]
	if s.reload>0:
		s.reload = maxf(0,s.reload-dt)
		if s.reload==0: s.ammo = spec.cap
	elif spec.cap>0 and (f&2 or s.ammo==0) and s.ammo<spec.cap: s.reload = spec.time
	elif f&1 and s.delay<=0: shoot(id,f&16)

func shoot(id,ads):
	var s = state[id]
	var spec = Arsenal.ITEMS[s.weapon]
	if spec.cap>0: s.ammo -= 1
	s.shots += 1
	s.delay = spec.delay
	var origin = s.pos+EYE
	var dir = Arsenal.direction(s,actors[id].velocity.length(),ads)
	s.heat = minf(6,s.heat+1)
	var query = PhysicsRayQueryParameters3D.create(origin,origin+dir*spec.reach,1,[actors[id].get_rid()])
	var result = get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty(): return
	if not result.collider.has_meta("player"):
		var finish = result.collider.get_meta("finish","concrete")
		if mode!="server": yard.impact(result.position,result.normal,finish)
		if mode in ["server","host"]: surface_hit.rpc(result.position,result.normal,finish)
		return
	var target = result.collider.get_meta("player")
	var victim = state[target]
	if victim.hp<=0 or victim.team==s.team: return
	s.hits += 1
	var amount = spec.head if result.position.y-victim.pos.y>=1.5 else spec.damage
	if operation and id<0:
		amount = [6,10,15][operation.level]
		operation.warning = .68
		operation.source = s.pos
	victim.hp = maxi(0,victim.hp-amount)
	if victim.hp == 0:
		s.kills += 1
		victim.dead = 1.6
		actors[target].collision_layer = 0

@rpc("authority","call_remote","unreliable")
func surface_hit(point:Vector3,normal:Vector3,finish:String):
	if mode=="client": yard.impact(point,normal,finish)
