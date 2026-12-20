extends SceneTree
const BASE=preload("res://tools/balance_endless.gd")
const STAGE=preload("res://game/main.tscn")

class BoltBot extends BASE.StrongBot:
	func _wanted(_n: Scarecrow) -> StringName:
		return &"lightning"

class ReactBot extends BASE.StrongBot:
	func _wanted(n: Scarecrow) -> StringName:
		if n and n.is_burning() and not n.is_boss() and (n.enemy_type()==&"scarecrow" or n.enemy_type()==&"shield" and not n.is_shield_standing()):return &"lightning"
		return super._wanted(n)

class FreeBot extends BASE.StrongBot:
	func _mark() -> void:
		pass

func _initialize():
	go.call_deferred()

func snap(g, at):
	var total=0
	var wall=0
	var high=0
	var active=[]
	for e in g.enemies.get_children():
		if e.is_queued_for_deletion() or e.is_dead():continue
		if e.is_boss():
			active.append([e.enemy_type(),snapped(e.hp/e.max_hp(),0.001)])
		else:
			total+=1
			if e.position.y>=380: high+=1
			if e.at_wall: wall+=1
	return [at,snapped(g.gate_hp,0.1),g.kills,g.card_xp,g.cards_taken.size(),total,high,wall,active]

func go():
	var args=OS.get_cmdline_user_args()
	var rule=args[0]
	var first=int(args[1])
	var count=int(args[2])
	var step=int(args[3])
	var cap=float(args[4])
	var policy=StringName(args[5])
	var stacked=policy==&"allcards" or policy==&"bolt"
	for i in range(first,first+count):
		var g=STAGE.instantiate()
		root.add_child(g)
		await process_frame
		g.menus_enabled=true
		g.start_mode(Game.Mode.ENDLESS)
		g.gate_damage_enabled=true
		g.rng.seed=i
		g.card_rng.seed=i
		g.boss_rng.seed=i
		var roll=RandomNumberGenerator.new()
		roll.seed=i
		if stacked:
			for id: StringName in Tuning.CARDS:
				for lv in (Tuning.CARDS[id]["values"] as Array).size():
					g.card_offer.assign([id])
					g.take_card(id)
		var b= BoltBot.new(g,self,&"e2_right",&"e2_right") if policy==&"bolt" else BASE.StrongBot.new(g,self,&"e2_right",BASE.ELEMENT_POLICY[policy])
		if rule.begins_with("react"): b=ReactBot.new(g,self,&"e2_right",&"e2_right")
		if rule.begins_with("free"): b=FreeBot.new(g,self,&"e2_right",BASE.ELEMENT_POLICY[policy])
		var picks=[]
		if policy in BASE.PICKS: picks=BASE.PICKS[policy].duplicate()
		if rule.begins_with("rush") or rule.contains("seek"):
			picks.erase(&"multishot")
			picks.push_front(&"multishot")
		if rule.contains("seek"):
			picks.erase(&"homing")
			picks.push_front(&"homing")
		if rule.begins_with("react"): picks.push_front(&"overload")
		var rec={"rule":rule,"seed":i,"step":step,"policy":policy,"bosses":[],"snap":[],"picks":[],"offers":[],"waves":[],"discharges":[],"damage":{},"last":"","shots":{},"shatters":0,"shardkills":0,"arrowstats":{},"full":0 if stacked else -1}
		g.archer.fired.connect(func(a):
			rec.shots[a.element]=rec.shots.get(a.element,0)+1
			var k=str(g.card_level(&"multishot"))+"_"+str(int(a.homing))
			if not rec.arrowstats.has(k):rec.arrowstats[k]=[0,0,0]
			rec.arrowstats[k][0]+=1
			a.tree_exiting.connect(func():
				if a.hit_count()>0: rec.arrowstats[k][1]+=1
				if a.hit_count()>1: rec.arrowstats[k][2]+=1))
		var boss_nodes=[]
		g.enemies.child_entered_tree.connect(func(e):
			if e is Scarecrow:
				e.died.connect(func():
					if e._shattered_by:rec.shardkills+=1
					if e.is_frozen() and not e.is_boss() and not e._shattered_by and g.mods.shatters():rec.shatters+=1)
				if g.elapsed>=235 and g.elapsed<=355 and not e.is_boss() and not e.summoned:rec.waves.append([snapped(g.elapsed,0.01),g.spawn_events,e.enemy_type()])
				if e.is_boss():
					var data={"kind":e.enemy_type(),"at":snapped(g.elapsed,0.01),"max":snapped(e.max_hp(),0.1),"gate":snapped(g.gate_hp,0.1),"cards":g.cards_taken.size(),"killed":-1}
					data.first_damage=-1
					data.prev_dead=rec.bosses.is_empty() or rec.bosses[-1].killed>0
					data.hp15=-1
					rec.bosses.append(data)
					boss_nodes.append(e)
					e.died.connect(func():
						data.killed=snapped(g.elapsed,0.01)
						if data.first_damage<0:data.first_damage=data.killed
						data.gate_after=snapped(g.gate_hp,0.1))
				var source=("summon_" if e.summoned else "")+str(e.enemy_type())
				e.attacking_gate.connect(func(d):
					if g.gate_hp<=0 and rec.last!="":return
					rec.last=source
					var k=str(int(g.elapsed/15.0)*15)
					if not rec.damage.has(k): rec.damage[k]={}
					rec.damage[k][source]=rec.damage[k].get(source,0.0)+d*g.gate_damage_factor))
		g.storm_discharged.connect(func():rec.discharges.append(snapped(g.elapsed,0.01)))
		var tick=0
		var next=30
		while g.state==Game.State.PLAYING and g.elapsed<cap:
			if not boss_nodes.is_empty() and is_instance_valid(boss_nodes[-1]):
				var boss=boss_nodes[-1]
				var log_entry=rec.bosses[-1]
				if log_entry.first_damage<0 and boss.hp < boss.max_hp()-0.01: log_entry.first_damage=snapped(g.elapsed,0.01)
				if log_entry.hp15<0 and g.elapsed>=log_entry.at+15: log_entry.hp15=snapped(boss.hp/boss.max_hp(),0.001)
			if g.elapsed+0.000001>=next:
				rec.snap.append(snap(g,next))
				next+=15
			if not g.card_offer.is_empty():
				rec.offers.append(g.card_offer.duplicate())
				var id=g.card_offer[0]
				if policy==&"random":
					id=g.card_offer[roll.randi_range(0,g.card_offer.size()-1)]
				else:
					var order=picks
					if rule.begins_with("avoid") or (rule.begins_with("one") and g.card_level(&"multishot")>0):
						order=picks.duplicate()
						order.erase(&"multishot")
						order.push_back(&"multishot")
					for cid in order:
						if g.card_offer.has(cid):
							id=cid
							break
				rec.picks.append([snapped(g.elapsed,0.01),id,g.offer_is_bonus,g.card_xp])
				g.take_card(id)
				if g.cards_taken.size()==47: rec.full=snapped(g.elapsed,0.01)
			if tick%step==0: b.step()
			tick+=1
			await physics_frame
		rec.end=snapped(g.elapsed,0.01)
		rec.capped=g.state==Game.State.PLAYING
		rec.final=snap(g,rec.end)
		print("ROW ",JSON.stringify(rec))
		b.release()
		g.queue_free()
		await process_frame
	quit(0)

