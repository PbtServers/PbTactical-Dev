extends RefCounted

static func pose(gun,weapon,t,kick=0.0):
	var mag = gun.get_node("Magazine")
	var support = gun.get_node("Support")
	var reach = smoothstep(.02,.29,t)*(1-smoothstep(.72,.99,t))
	var dip = smoothstep(.29,.49,t)*(1-smoothstep(.52,.72,t))
	var arc = sin(reach*PI)
	mag.position = Vector3(-.052*dip,-.245*dip,.025*dip)
	var grip = Vector3(.0,-.164,.124) if weapon==0 else Vector3(.024,-.056,.012)
	support.position = grip*reach+mag.position+Vector3(-.054,-.057,0)*arc
	support.rotation.z = -.13*arc
	articulate(gun,weapon,support,t)
	if weapon==1: gun.get_node("Slide").position.z = .048*pow(kick,2)

# Each digit pivots around its own base, in model coordinates.
static func articulate(gun,weapon,support,t):
	for i in 5:
		var digit = gun.get_node("Digit"+str(i))
		var delay = .009*(4-i)
		var release = smoothstep(.015+delay,.105+delay,t)*(1-smoothstep(.18+delay,.262+delay,t))
		var return_trip = smoothstep(.71+delay,.79+delay,t)*(1-smoothstep(.867+delay,.96+delay,t))
		var spread = maxf(release,return_trip)
		var pivot = Vector3(-.042,-.063,-.203-i*.025) if weapon==0 else Vector3(-.065,-.105-i*.019,.047)
		var axis = Vector3.BACK if weapon==0 else Vector3.DOWN
		var angle = (-.32+.026*i)*spread
		if i==4:
			pivot = Vector3(-.06,-.051,-.175) if weapon==0 else Vector3(-.062,-.115,.073)
			axis = Vector3.BACK
			angle = .36*spread
		var turn = Basis(axis,angle)
		digit.transform = support.transform*Transform3D(turn,pivot-turn*pivot)
		# The second joint is relative to the moving base, never to the weapon.
		var hinge = Vector3(.024,-.059,-.203-i*.025) if weapon==0 else Vector3(-.014,-.105-i*.019,-.002)
		var curl = -.36*spread
		if i==4:
			hinge = Vector3(-.053,.011,-.212) if weapon==0 else Vector3(-.055,-.068,.028)
			curl = .23*spread
		var bend = Basis(axis,curl)
		gun.get_node("Tip"+str(i)).transform = digit.transform*Transform3D(bend,hinge-bend*hinge)
