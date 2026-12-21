extends Node2D

const PATCH_TIME = 2.4
const WALK = 156.0
const SPRINT = 245.0
const CROUCH = 76.0
var health := 100.0
var stamina := 100.0
var exhausted := false
var regen_delay := 0.0
var protection := 0.0
var bleeding := 0.0
var limp := 0.0
var patch := 0.0
var crouching := false
var sprinting := false
var moving := false
var gait := 0.0
var breath := 0.0
var light_on := true
var stone_age := false
var has_pick := false

func hit(lunge: bool) -> bool:
	if protection > 0 or health <= 0:
		return false
	health = maxf(0,health-(42 if lunge else 28))
	protection = 2.0
	bleeding = 12.0
	limp = 16.0 if lunge else 9.0
	patch = 0
	return true

func speed(crouch: bool, sprint: bool) -> float:
	crouching = crouch
	sprinting = sprint and not crouch and not exhausted and stamina > 0
	var pace = CROUCH if crouching else SPRINT if sprinting else WALK
	return pace*.8 if limp > 0 else pace

func noise() -> float:
	return .32 if crouching else 1.7 if sprinting else 1.0

func tick(dt: float, distance: float, treating: bool):
	moving = distance > 0
	sprinting = sprinting and moving
	gait += distance*PI/46.0
	breath += dt*(3.0+(100-stamina)*.055)
	protection = maxf(0,protection-dt)
	limp = maxf(0,limp-dt)
	if sprinting:
		stamina = maxf(0,stamina-20*dt)
		regen_delay = 1.1
		exhausted = stamina == 0
	elif regen_delay > 0:
		regen_delay = maxf(0,regen_delay-dt)
	else:
		stamina = minf(100,stamina+dt*(13 if moving else 21))
		if stamina >= 30:
			exhausted = false

	if bleeding > 0:
		health = maxf(0,health-minf(dt,bleeding))
		bleeding = maxf(0,bleeding-dt)
	if health <= 0:
		return
	if treating and not moving and (bleeding > 0 or limp > 0):
		patch += dt
		if patch >= PATCH_TIME:
			bleeding = 0
			limp = 0
			patch = 0
			health = minf(100,health+10)
	else:
		patch = 0
		if not moving and bleeding == 0 and limp == 0 and protection == 0:
			health = minf(100,health+1.5*dt)

func _draw():
	var ink = Color('171c20')
	var suit = Color('ac7048') if stone_age else Color('c55b2d')
	var trim = Color('d8c9a4')
	var swing = sin(gait) if moving else 0.0
	var step = swing*(8 if sprinting else 3 if crouching else 5)
	var heave = sin(breath)*(1.0 if stamina>35 else 1.8)
	var lean = maxf(0,swing)*3 if limp > 0 else 0.0
	draw_circle(Vector2.ZERO,16,Color(0,0,0,.4))
	for side in [-1,1]:
		var reach = step*side*(.35 if limp>0 and side==1 else 1.0)
		var boot = Vector2(-6+reach,side*7)
		draw_rect(Rect2(boot-Vector2(6,4),Vector2(12,8)),ink)
		draw_line(boot,Vector2(0,side*5),Color('76412e'),6)
	var torso = Vector2(heave+(3 if sprinting else 0),lean)
	draw_set_transform(torso,0,Vector2(.85,.8) if crouching else Vector2.ONE)
	draw_rect(Rect2(-10,-14,19,28),ink)
	for side in [-1,1]:
		var shoulder = Vector2(-1,side*12)
		var hand = Vector2(11-step*side*.5,side*10)
		if patch > 0:
			hand = Vector2(8,side*3)
		draw_line(shoulder,hand,ink,10)
		draw_line(shoulder,hand,suit,7)
		draw_circle(shoulder,5,suit)
		draw_line(shoulder+Vector2(2,-4),shoulder+Vector2(2,4),trim,2)
		draw_circle(hand,4,ink)
		if stone_age:
			draw_circle(hand,3,Color('d6956b'))
			if side == 1 and has_pick:
				draw_colored_polygon(PackedVector2Array([hand+Vector2(0,-4),hand+Vector2(12,-2),hand+Vector2(0,4)]),Color('b8b5a6'))
		elif side == 1:
			draw_rect(Rect2(hand-Vector2(1,3),Vector2(11,6)),Color('393d39'))
			draw_rect(Rect2(hand+Vector2(9,-4),Vector2(3,8)),Color('ffedbc') if light_on else ink)
	if stone_age:
		draw_rect(Rect2(-9,-12,17,24),suit)
		draw_line(Vector2(-9,-10),Vector2(6,11),trim,3)
		draw_circle(Vector2(3,0),10,ink)
		draw_circle(Vector2(5,0),8,Color('d6956b'))
		draw_circle(Vector2(1,0),8,Color('402c24'))
		draw_arc(Vector2(1,0),6,2,4.4,8,Color('78503a'),2)
		return
	# Scuffed field pack, pressure gauge and cracked visor.
	draw_rect(Rect2(-15,-10,10,20),ink)
	draw_rect(Rect2(-13,-8,7,16),Color('706550'))
	draw_rect(Rect2(-12,-6,3,5),Color('e94731') if bleeding>0 else Color('8ac5af'))
	draw_circle(Vector2(3,0),11,ink)
	draw_circle(Vector2(3,0),9.5,trim)
	draw_circle(Vector2(5,0),8,Color('233438'))
	draw_arc(Vector2(5,0),6,-1.5,-.25,9,Color('88b7b5'),2)
	draw_polyline(PackedVector2Array([Vector2(11,5),Vector2(6,2),Vector2(8,1),Vector2(4,-2)]),Color('83969a'),1)
	if bleeding > 0:
		draw_line(Vector2(-6,-12),Vector2(2,-9),Color('8c211b'),3)
	if protection > 1.65:
		draw_circle(Vector2.ZERO,17,Color(1,.16,.05,(protection-1.65)*1.6))
