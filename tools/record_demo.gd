extends Node

## Short video demo scene for Godot built-in Movie Maker (--write-movie).
## Demonstrates 2D granular sand draining progressively + 3D vehicle unblocking in real time.

var _cp: CombinedPlayground = null
var _frame_idx: int = 0


func _ready() -> void:
	var packed: PackedScene = load("res://scenes/playground/combined_playground.tscn")
	_cp = packed.instantiate()
	add_child(_cp)
	_cp.sim.set_outlet_open(true)
	_cp._update_gate_button()


func _process(_delta: float) -> void:
	_frame_idx += 1
	# At frame 20: try blocked Minibus (triggers bump animation)
	if _frame_idx == 20:
		_trigger_vehicle("minibus_rose")
	# At frame 40: free Bus Cielo so it glides out right
	elif _frame_idx == 40:
		_trigger_vehicle("bus_sky")
	# At frame 75: Minibus Rosa is now unblocked and glides up!
	elif _frame_idx == 75:
		_trigger_vehicle("minibus_rose")
	elif _frame_idx == 90:
		_trigger_vehicle("car_mint")


func _trigger_vehicle(vid: String) -> void:
	for sp: VehicleSpec in _cp.specs:
		if sp.id == vid and not sp.exited:
			var vnode: StylizedVehicle3D = _cp.vehicle_nodes.get(vid, null)
			if vnode == null or vnode.is_moving():
				return
			var check: Dictionary = VehicleBlocker.check_path(sp, _cp.specs, 14.0, 0.08)
			if bool(check["blocked"]):
				vnode.trigger_blocked_feedback()
				_cp._status_label.text = "BLOQUEADO: %s bloqueado por %s." % [sp.display_name, str(check["blocker_id"])]
			else:
				vnode.start_moving()
				_cp._status_label.text = "LIBRE: %s avanzando." % sp.display_name
			return
