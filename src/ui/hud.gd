extends Node2D

const PAPER = Color('f6e8c6')
const GOLD = Color('ffca61')
const RED = Color('ff7356')
const MINT = Color('88d5b5')
@onready var game = owner

func text_at(x,y,message,size,color = PAPER,width = -1):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),message,HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width,size,color)

func meter(x: int, label: String, value: float, color: Color):
	text_at(x,26,label,14,color)
	draw_rect(Rect2(x+78,16,110,9),Color('403c33'))
	draw_rect(Rect2(x+78,16,1.1*value,9),color)

func _draw():
	if game.state == game.RUNNING:
		var suit = game.explorer
		draw_rect(Rect2(0,0,1152,40),Color('100f0dfa'))
		var color = GOLD if game.charge>5 else RED
		text_at(22,26,'LIGHT   '+('ON' if game.light_on else 'OFF'),15,color)
		for i in 24:
			draw_rect(Rect2(124+i*7,14,5,13),color if i<game.charge else Color('443c2a'))
		meter(324,'HP  %03d' % ceili(suit.health),suit.health,RED if suit.health<40 or suit.bleeding>0 else PAPER)
		meter(539,'STAMINA',suit.stamina,GOLD if suit.exhausted else MINT)
		var stance = 'CROUCH' if suit.crouching else 'SPRINT' if suit.sprinting else 'EXHAUSTED' if suit.exhausted else ''
		text_at(760,26,stance,14,MINT)
		text_at(902,26,'TIME   %04ds      ESC   PAUSE' % game.elapsed,15)
		if suit.patch>0:
			text_at(0,608,'SEALING WOUND   %d%%' % int(100*suit.patch/suit.PATCH_TIME),16,MINT,1152)
		elif suit.bleeding>0 or suit.limp>0:
			var injury = 'BLEEDING' if suit.bleeding>0 else 'LIMPING'
			text_at(0,608,injury+'   /   Stand still and hold E to patch',16,RED,1152)
		if game.charge == 0:
			text_at(0,639,'BATTERY EMPTY   /   Find a yellow cell',16,GOLD,1152)
		return

	draw_rect(Rect2(0,0,1152,648),Color(0,0,0,.48))
	draw_rect(Rect2(242,112,668,424),Color('12120ff5'))
	draw_rect(Rect2(242,112,668,3),GOLD)
	text_at(0,157,'THE NOWHERE     /     SEED  %08X' % game.world.world_seed,16,GOLD,1152)
	if game.state == game.TITLE:
		text_at(0,225,'XENOGENESIS',52,PAPER,1152)
		text_at(0,269,'WASD  move     /     Arrows  aim     /     F  light',17,PAPER,1152)
		text_at(0,301,'Shift  sprint     /     Ctrl  crouch     /     Hold E  patch while still',17,PAPER,1152)
		text_at(0,350,'Drive it back with light. If it braces, sidestep.',18,PAPER,1152)
		text_at(0,381,'Yellow cells restore %d seconds of power.' % game.CELL_POWER,17,PAPER,1152)
		if game.save_available:
			text_at(0,434,'[ C ]    CONTINUE EXPEDITION',19,MINT,1152)
		text_at(0,475,'[ SPACE ]    NEW EXPEDITION',19,GOLD,1152)
	elif game.state == game.PAUSED:
		text_at(0,247,'PAUSED',48,PAPER,1152)
		text_at(0,327,'[ ESC ]    RESUME',19,MINT,1152)
		text_at(0,385,'[ ENTER ]    SAVE AND RETURN TO TITLE',19,GOLD,1152)
		text_at(0,430,'Replaces the previous manual save.',16,PAPER,1152)
	else:
		text_at(0,247,'SIGNAL LOST',48,PAPER,1152)
		text_at(0,335,'Survived  %ds      /      Best  %ds' % [game.elapsed,game.best],23,PAPER,1152)
		text_at(0,445,'[ SPACE ]    RETURN TO TITLE',19,GOLD,1152)
	text_at(0,513,game.save_message,16,RED,1152)
