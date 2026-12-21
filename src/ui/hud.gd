extends Node2D

const Inventory = preload('res://src/player/inventory.gd')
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

func icon(id: String, point: Vector2, scale_factor := 1.0):
	draw_set_transform(point,0,Vector2.ONE*scale_factor)
	match id:
		'stone', 'pick', 'glowstone':
			var tip = Vector2(15,-17) if id != 'stone' else Vector2(6,-10)
			var left = Vector2(-15,3)
			var base = Vector2(-5,14)
			var edge = Vector2(13,7)
			draw_colored_polygon(PackedVector2Array([left,base,edge,tip]),Color('407f90') if id == 'glowstone' else Color('736960'))
			draw_colored_polygon(PackedVector2Array([left,base,tip]),Color('94e9ee') if id == 'glowstone' else Color('c5b49c'))
			if id == 'pick':
				draw_line(base,tip,PAPER,2)
		'metal':
			for i in 3:
				var p = Vector2(-17+i*3,6-i*9)
				draw_rect(Rect2(p,Vector2(28,10)),Color('646c72'))
				draw_rect(Rect2(p,Vector2(28,6)),Color('c6c9c4'))
				draw_circle(p+Vector2(23,3),2,Color('363c42'))
		'wire':
			for i in 4:
				draw_arc(Vector2(i*2-3,i-2),12,0,TAU,24,Color('e08447') if i%2 else Color('9d4d31'),3)
			draw_line(Vector2(3,11),Vector2(18,16),GOLD,2)
		'board':
			draw_rect(Rect2(-17,-13,34,26),Color('498674'))
			for i in 5:
				draw_rect(Rect2(-12+i*5,8,3,6),GOLD)
			draw_rect(Rect2(-12,-9,14,13),Color('22292d'))
			for i in 3:
				draw_rect(Rect2(6,-9+i*5,7,3),MINT)
		'glass':
			draw_colored_polygon(PackedVector2Array([Vector2(-16,9),Vector2(2,-16),Vector2(16,-8),Vector2(7,15)]),Color('76adca'))
			draw_line(Vector2(-11,8),Vector2(3,-11),Color('deffff'),3)
		'polymer':
			for i in 3:
				draw_circle(Vector2(i*3-3,5-i*5),12,Color('7d6393') if i<2 else Color('c6a4da'),false,5)
	draw_set_transform(Vector2.ZERO)

func draw_pack():
	var slots = game.inventory.slots
	var grams = Inventory.mass(slots)
	var ratio = float(grams)/Inventory.LIMIT
	var accent = GOLD if ratio >= .8 else MINT
	draw_rect(Rect2(0,0,1152,648),Color('080908b8'))
	draw_rect(Rect2(148,82,856,484),Color('151614fa'))
	draw_rect(Rect2(148,82,856,3),GOLD)
	text_at(180,131,'BELONGINGS' if game.stone_age else 'FIELD PACK',26,PAPER)
	text_at(180,159,'HAND CRAFT   /   2 STONE  →  1 PICK   •   C OUTSIDE PACK' if game.stone_age else 'ENGINEER   /   PERSONAL CARGO',13,MINT)
	text_at(682,128,'LOAD     %.2f / %d kg' % [grams/1000.0,Inventory.LIMIT/1000],17,accent)
	draw_rect(Rect2(682,145,288,6),Color('403c33'))
	draw_rect(Rect2(682,145,288*ratio,6),accent)
	for i in slots.size():
		var pos = Vector2(180+i%Inventory.COLUMNS*94,184+i/Inventory.COLUMNS*94)
		var rect = Rect2(pos,Vector2(86,86))
		draw_rect(rect,Color('39352a') if game.cursor == i else Color('222522'))
		var border = GOLD if game.cursor == i else Color('393c35')
		draw_rect(rect,MINT if game.selected == i else border,false,2)
		if i < Inventory.COLUMNS:
			text_at(pos.x+7,pos.y+17,str(i+1),12,GOLD)
		if not slots[i].is_empty():
			icon(slots[i].id,pos+Vector2(43,39))
			text_at(pos.x+54,pos.y+77,'×%d' % slots[i].qty,14)
	var item = slots[game.cursor]
	text_at(682,207,'SLOT  %02d    /    %02d' % [game.cursor+1,slots.size()],14,GOLD)
	if not item.is_empty():
		var spec = Inventory.ITEMS[item.id]
		icon(item.id,Vector2(726,274),2.2)
		text_at(682,353,spec.label,24)
		text_at(682,382,spec.note,16)
		text_at(682,420,'Stack   %d / %d      •      %d g each' % [item.qty,spec.stack,spec.grams],15,MINT)
		text_at(682,449,'Total   %.2f kg' % (item.qty*spec.grams/1000.0),15)
	else:
		text_at(682,271,'Empty slot',22)
		text_at(682,303,'Gather loose stones with E.' if game.stone_age else 'Salvage wrecks with E.',16,MINT)
	draw_line(Vector2(180,478),Vector2(970,478),Color('44463d'))
	if game.selected >= 0:
		text_at(180,510,'Moving slot %02d     /     Enter  place, merge or swap     /     Esc  cancel' % (game.selected+1),16,MINT)
	else:
		text_at(180,510,'Arrows  navigate     /     1–5  quick slots     /     Enter  move     /     X  drop stack     /     Tab  close',16)
	var pile = game.inventory.caches.get(game.world.tile(game.player),[])
	text_at(180,541,'ON GROUND   /   %d     •     Close pack and press R to recover a stack.' % pile.size(),14,MINT)

func _draw():
	if game.state == game.PACK:
		draw_pack()
		return
	if game.state == game.RUNNING:
		var suit = game.explorer
		draw_rect(Rect2(0,0,1152,40),Color('100f0dfa'))
		if game.stone_age:
			var tool = 'STONE PICK' if game.inventory.has_item('pick') else 'BARE HANDS'
			text_at(22,26,tool,15,GOLD)
			if game.inventory.has_item('glowstone'):
				text_at(164,26,'GLOWSTONE',15,MINT)
		else:
			var color = GOLD if game.charge>5 else RED
			text_at(22,26,'LIGHT   '+('ON' if game.light_on else 'OFF'),15,color)
			for i in 24:
				draw_rect(Rect2(124+i*7,14,5,13),color if i<game.charge else Color('443c2a'))
		meter(324,'HP  %03d' % ceili(suit.health),suit.health,RED if suit.health<40 or suit.bleeding>0 else PAPER)
		meter(539,'STAMINA',suit.stamina,GOLD if suit.exhausted else MINT)
		var stance = 'CROUCH' if suit.crouching else 'SPRINT' if suit.sprinting else 'EXHAUSTED' if suit.exhausted else ''
		text_at(760,26,stance,14,MINT)
		var minutes = floori(game.local_hours()*60)
		text_at(874,26,'DAY %02d    %02d:%02d     ESC  PAUSE' % [1+minutes/1440,(minutes/60)%24,minutes%60],15)
		var tile = game.world.tile(game.player)-game.world.start_tile
		draw_rect(Rect2(12,50,300,27),Color('100f0dcf'))
		text_at(22,69,'GRID  %+04d  %+04d   /   TAB  PACK   %.2f / %d kg' % [tile.x,tile.y,Inventory.mass(game.inventory.slots)/1000.0,Inventory.LIMIT/1000],13,PAPER)
		draw_rect(Rect2(1052,50,88,27),Color('100f0dcf'))
		text_at(1052,69,'%d FPS' % Engine.get_frames_per_second(),13,MINT,88)
		var status = ''
		var pile = game.inventory.caches.get(game.world.tile(game.player),[])
		if not pile.is_empty():
			draw_rect(Rect2(12,82,300,27),Color('100f0dcf'))
			text_at(22,101,'R   /   Recover stack     •     %d on ground' % pile.size(),13,MINT)
		if game.elapsed < game.pickup_until and game.salvage_progress == 0:
			status = game.feedback
		elif game.nearby_wreck != game.NO_TARGET:
			var source = game.resources[game.world.props[game.nearby_wreck]]
			var action = 'Hold E to gather' if game.stone_age else 'Hold E to salvage'
			if game.salvage_progress > 0:
				action = ('Gathering' if game.stone_age else 'Dismantling')+' %d%%' % int(100*game.salvage_progress/game.SALVAGE_TIME)
			if game.needs_pick:
				action = 'Requires stone pick   /   C with 2 stone'
			if game.pack_full:
				action = 'No room  /  Tab for pack'
			status = '%s   /   %s   /   %s' % [source.label,action,Inventory.describe(source.loot)]
		elif game.stone_age:
			if game.salvaged.is_empty():
				status = 'Walk two tiles west. Hold E at the loose stones.'
			elif game.inventory.has_item('stone') and not game.inventory.has_item('pick'):
				status = 'C   /   Knap two stones into a hand pick.'
			elif game.inventory.has_item('pick') and game.salvaged.size() == 1:
				status = 'Look for blue crystals three tiles east of your starting point.'
		elif game.salvaged.is_empty() and game.elapsed < 18 and not game.legacy_map:
			status = 'First salvage: wreckage two tiles west of landing.'
		if not status.is_empty():
			draw_rect(Rect2(170,579,812,42),Color('100f0de6'))
			text_at(0,606,status,16,MINT,1152)
		if not game.stone_age and game.charge == 0:
			text_at(0,639,'BATTERY EMPTY   /   Find a yellow cell',16,GOLD,1152)
		return

	draw_rect(Rect2(0,0,1152,648),Color(0,0,0,.48))
	draw_rect(Rect2(242,112,668,424),Color('12120ff5'))
	draw_rect(Rect2(242,112,668,3),GOLD)
	text_at(0,157,('STONE AGE' if game.stone_age else 'FIELD ENGINEER')+'     /     WORLD  %08X' % game.world.world_seed,16,GOLD,1152)
	if game.state == game.TITLE:
		text_at(0,225,'XENOGENESIS',52,PAPER,1152)
		text_at(0,269,'WASD  move     /     Hold E  gather     /     C  knap stone pick',17,PAPER,1152)
		text_at(0,301,'Shift  sprint     /     Ctrl  crouch     /     Tab  belongings',17,PAPER,1152)
		text_at(0,350,'You are alone on a planet of dust and stone.',18,PAPER,1152)
		text_at(0,381,'Start with bare hands. Find a source of light before dark.',17,PAPER,1152)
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
