extends RefCounted

const COLUMNS = 5
const ROWS = 3
const LIMIT = 24000 # grams
const ITEMS = {
	'stone': {'label':'Loose stone','short':'stone','grams':600,'stack':8,'note':'Two stones make a hand pick.'},
	'pick': {'label':'Stone pick','short':'pick','grams':850,'stack':1,'note':'Chips blue mineral outcrops.'},
	'glowstone': {'label':'Glowstone','short':'glowstone','grams':250,'stack':8,'note':'Casts a faint light at night.'},
	'metal': {'label':'Metal scrap','short':'metal','grams':500,'stack':10,'note':'Bent sheet and steel offcuts.'},
	'wire': {'label':'Copper wire','short':'wire','grams':100,'stack':12,'note':'Conductive copper winding.'},
	'board': {'label':'Electronics','short':'board','grams':150,'stack':6,'note':'Boards with salvageable chips.'},
	'glass': {'label':'Glass','short':'glass','grams':300,'stack':6,'note':'Shards of solar cover glass.'},
	'polymer': {'label':'Polymer','short':'polymer','grams':200,'stack':8,'note':'Insulating seals and casings.'},
}

var slots := []
var caches := {}

func _init():
	for i in COLUMNS*ROWS:
		slots.append({})

static func mass(contents: Array) -> int:
	var grams = 0
	for item in contents:
		if not item.is_empty():
			grams += ITEMS[item.id].grams*item.qty
	return grams

static func describe(bundle: Dictionary) -> String:
	var parts = PackedStringArray()
	var grams = 0
	for id in bundle:
		var label = 'boards' if id == 'board' and bundle[id] > 1 else ITEMS[id].short
		parts.append('%d %s' % [bundle[id],label])
		grams += ITEMS[id].grams*bundle[id]
	return '  +  '.join(parts)+'   /   %.2f kg' % (grams/1000.0)

# Plan the entire transfer before committing it: a wreck is never partially consumed.
func add(bundle: Dictionary, preview := false) -> bool:
	var result = slots.duplicate(true)
	var grams = mass(slots)
	for id in bundle:
		var left = bundle[id]
		if not ITEMS.has(id) or not left is int or left <= 0:
			return false
		var spec = ITEMS[id]
		grams += left*spec.grams
		if grams > LIMIT:
			return false
		for item in result:
			if item.get('id') == id:
				var moved = mini(left,spec.stack-item.qty)
				item.qty += moved
				left -= moved
		while left > 0:
			var index = result.find({})
			if index < 0:
				return false
			var amount = mini(left,spec.stack)
			result[index] = {'id':id,'qty':amount}
			left -= amount
	if not preview:
		slots = result
	return true

func has_item(id: String) -> bool:
	for item in slots:
		if item.get('id') == id:
			return true
	return false

func knap_pick() -> String:
	var remaining = 2
	var result = slots.duplicate(true)
	for i in result.size():
		if result[i].get('id') != 'stone':
			continue
		var used = mini(remaining,result[i].qty)
		result[i].qty -= used
		remaining -= used
		if result[i].qty == 0:
			result[i] = {}
		if remaining == 0:
			break
	if remaining > 0:
		return 'Gather two loose stones first.'
	var index = result.find({})
	if index < 0:
		return 'Free a slot for the stone pick.'
	result[index] = {'id':'pick','qty':1}
	slots = result
	return 'Stone pick made. Hold E at a blue outcrop.'

func move_stack(source: int, target: int):
	var item = slots[source]
	var other = slots[target]
	if source == target or item.is_empty():
		return
	if other.get('id') == item.id:
		var amount = mini(item.qty,ITEMS[item.id].stack-other.qty)
		other.qty += amount
		item.qty -= amount
		if item.qty == 0:
			slots[source] = {}
	else:
		slots[source] = other
		slots[target] = item

func drop(index: int, tile: Vector2i):
	if not slots[index].is_empty():
		caches.get_or_add(tile,[]).append(slots[index])
		slots[index] = {}

func retrieve(tile: Vector2i) -> Dictionary:
	var pile = caches.get(tile,[])
	for i in pile.size():
		var item = pile[i]
		var bundle = {item.id:item.qty}
		if add(bundle):
			pile.remove_at(i)
			if pile.is_empty():
				caches.erase(tile)
			return bundle
	return {}

static func valid_stack(item: Variant) -> bool:
	if not item is Dictionary or not ITEMS.has(item.get('id')):
		return false
	return item.get('qty') is int and item.qty > 0 and item.qty <= ITEMS[item.id].stack

static func valid(data: Dictionary) -> bool:
	if not data.get('slots') is Array or data.slots.size() != COLUMNS*ROWS or not data.get('caches') is Dictionary:
		return false
	for item in data.slots:
		if not item is Dictionary or (not item.is_empty() and not valid_stack(item)):
			return false
	for tile in data.caches:
		var pile = data.caches[tile]
		if not tile is Vector2i or not pile is Array or pile.is_empty():
			return false
		for item in pile:
			if not valid_stack(item):
				return false
	return mass(data.slots) <= LIMIT
