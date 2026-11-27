class_name ObjectPool
extends Node
## Lightweight reusable Node pool to avoid runtime allocation spikes on mobile.

var _scene: PackedScene = null
var _parent: Node = null
var _available: Array[Node] = []
var _active: Array[Node] = []
var _max_size: int = 32


func configure(scene: PackedScene, parent_node: Node, initial_size: int = 8, max_size: int = 32) -> void:
	_scene = scene
	_parent = parent_node
	_max_size = maxi(initial_size, max_size)
	for i: int in range(initial_size):
		var inst: Node = _create_instance()
		if inst != null:
			_deactivate(inst)
			_available.append(inst)


func acquire() -> Node:
	var inst: Node = null
	while _available.size() > 0:
		var candidate: Node = _available.pop_back()
		if is_instance_valid(candidate):
			inst = candidate
			break
	if inst == null:
		if _active.size() >= _max_size:
			return null
		inst = _create_instance()
	if inst != null:
		_activate(inst)
		_active.append(inst)
	return inst


func release(inst: Node) -> void:
	if not is_instance_valid(inst):
		return
	var idx: int = _active.find(inst)
	if idx >= 0:
		_active.remove_at(idx)
	_deactivate(inst)
	if _available.size() < _max_size:
		_available.append(inst)
	else:
		inst.queue_free()


func get_active_count() -> int:
	return _active.size()


func get_active_nodes() -> Array[Node]:
	return _active.duplicate()


func _create_instance() -> Node:
	if _scene == null or _parent == null:
		return null
	var inst: Node = _scene.instantiate()
	_parent.add_child(inst)
	return inst


func _activate(inst: Node) -> void:
	inst.set_process(true)
	inst.set_physics_process(true)
	if inst is CanvasItem:
		(inst as CanvasItem).visible = true


func _deactivate(inst: Node) -> void:
	inst.set_process(false)
	inst.set_physics_process(false)
	if inst is CanvasItem:
		(inst as CanvasItem).visible = false
