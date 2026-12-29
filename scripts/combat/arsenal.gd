extends RefCounted
const ITEMS = [
	{"name":"AR-07","cap":30,"time":1.65,"damage":34,"head":100,"delay":0.105,"reach":90.0,"spread":0.002,"kick":0.009},
	{"name":"P-12","cap":12,"time":1.15,"damage":42,"head":85,"delay":0.24,"reach":65.0,"spread":0.004,"kick":0.018},
	{"name":"Bastón","cap":0,"time":0.0,"damage":60,"head":60,"delay":0.46,"reach":2.1,"spread":0.0,"kick":0.0}
]
static func direction(s,speed,ads):
	var spread = ITEMS[s.weapon].spread
	if s.weapon!=2: spread += minf(speed,6)*0.0016+s.heat*0.0025
	var offset = Vector2.from_angle(randf()*TAU)*sqrt(randf())*spread*(0.4 if ads else 1.0)
	return -Basis.from_euler(Vector3(s.angle.y+offset.y,s.angle.x+offset.x,0)).z
