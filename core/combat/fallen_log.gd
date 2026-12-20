class_name FallenLog
extends RefCounted
## Remembers where bodies fell a moment ago, so an effect can raise something from
## them (SummonEffect's shades). Hits.deal() notes every killing blow, so any kill
## by any attacker counts. Entries belong to the room the body died in: they are
## only found from that room, and dropped once it is gone.

## Entries older than this are dropped even if nobody asked for them.
const KEEP_MSEC := 30000
const MAX_ENTRIES := 64


## One fallen body.
class Entry:
	## Where its feet were when it fell.
	var position: Vector3
	var time_msec: int
	## Its collision layer just before the killing blow (who it was an enemy of).
	var layer: int
	var look: BodyLook
	var _room: WeakRef

	func age_seconds() -> float:
		return (Time.get_ticks_msec() - time_msec) / 1000.0

	## True if it fell in `room` or anywhere below it.
	func in_room(room: Node) -> bool:
		var where := _room.get_ref() as Node if _room else null
		if where == null or room == null:
			return false
		return where == room or room.is_ancestor_of(where)

	func flat_distance(point: Vector3) -> float:
		return Vector2(position.x - point.x, position.z - point.z).length()


static var _entries: Array[Entry] = []


## Records that `body` just died. `layer` is its collision layer before the hit
## (bodies usually clear theirs as they die). Called by Hits.deal().
static func note(body: Node, layer: int) -> void:
	var body_3d := body as Node3D
	if body_3d == null or not body_3d.is_inside_tree():
		return
	_prune()
	var entry := Entry.new()
	entry.position = body_3d.global_position
	entry.time_msec = Time.get_ticks_msec()
	entry.layer = layer
	entry.look = BodyLook.from_body(body)
	entry._room = weakref(body.get_parent())
	_entries.append(entry)
	if _entries.size() > MAX_ENTRIES:
		_entries.pop_front()


## Bodies that fell in `room` within `radius` metres of `center` (flat distance)
## in the last `max_age` seconds, nearest first. `layer_mask` keeps only bodies
## that were on one of those layers (0 = any).
static func recent(room: Node, center: Vector3, radius: float, max_age: float, layer_mask: int = 0) -> Array[Entry]:
	_prune()
	var found: Array[Entry] = []
	for entry in _entries:
		if entry.age_seconds() > max_age:
			continue
		if layer_mask != 0 and (entry.layer & layer_mask) == 0:
			continue
		if entry.flat_distance(center) > radius or not entry.in_room(room):
			continue
		found.append(entry)
	found.sort_custom(func(a: Entry, b: Entry) -> bool: return a.flat_distance(center) < b.flat_distance(center))
	return found


## Uses up an entry, so the same body can't be raised twice.
static func forget(entry: Entry) -> void:
	_entries.erase(entry)


## How many entries are remembered (any room, any age). For tests.
static func size() -> int:
	return _entries.size()


## Forgets everything. For tests.
static func clear() -> void:
	_entries.clear()


static func _prune() -> void:
	var now := Time.get_ticks_msec()
	var kept: Array[Entry] = []
	for e in _entries:
		if now - e.time_msec <= KEEP_MSEC and e._room != null and e._room.get_ref() != null:
			kept.append(e)
	_entries = kept
