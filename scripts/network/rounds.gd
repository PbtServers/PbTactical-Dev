extends RefCounted
var phase = "espera"
var scores = [0,0]
var winner = -1
var number = 0

func counts(state,living=false):
	var result = [0,0]
	for s in state.values():
		if not living or s.hp>0: result[s.team] += 1
	return result

func prepare(game):
	number += 1
	phase = "inicio"
	game.clock = 3.0
	winner = -1
	for id in game.state: game.respawn(id)
	print("ROUND ",number)

func tick(game,dt):
	if counts(game.state).has(0):
		if phase!="espera":
			phase = "espera"
			game.clock = 90.0
			scores = [0,0]
			number = 0
			for id in game.state:
				game.state[id].kills = 0
				game.respawn(id)
		return
	game.clock = maxf(0,game.clock-dt)
	match phase:
		"espera": prepare(game)
		"inicio":
			if game.clock==0:
				game.clock = 90.0
				phase = "juego"
		"juego":
			var alive = counts(game.state,true)
			if game.clock>0 and not alive.has(0): return
			winner = -1 if alive[0]==alive[1] else int(alive[1]>alive[0])
			if winner>=0: scores[winner] += 1
			phase = "victoria" if scores.max()>=5 else "fin"
			game.clock = 6.0 if phase=="victoria" else 3.0
		"fin","victoria":
			if game.clock>0: return
			if phase=="victoria":
				scores = [0,0]
				number = 0
				for s in game.state.values(): s.kills = 0
			prepare(game)
