extends Node
class_name EdgeVitals

# Now optional! Blank triggers "Local Debug Mode" saving straight to Godot's sandbox storage
@export var production_api_domain: String = ""
@export var reporting_frequency_secs: float = 5.0 

var calculated_session_hash: String
var operational_clock_timer: Timer
var is_local_fallback_mode: bool = false
var local_log_file_path: String = "user://edge_vitals_local_db.json"

func _ready() -> void:
	# A. Determine execution target mode
	if production_api_domain.is_empty() or not production_api_domain.begins_with("http"):
		is_local_fallback_mode = true
		print("[EdgeVitals] 🛠️ Local Debug Mode Active: No server domain specified. Telemetry will dump to the console and %s" % ProjectSettings.globalize_path(local_log_file_path))
	else:
		print("[EdgeVitals] 🌐 Live Pipeline Active: Telemetry routing initialized for target: %s" % production_api_domain)

	# B. Generate unique tracking session hash
	calculated_session_hash = str(randi()) + "_" + str(Time.get_unix_time_from_system())
	
	# C. Safely build and process the handshake payload
	var os_name = OS.get_name()
	var engine_info = Engine.get_version_info()["string"]
	
	var initial_handshake = {
		"session_id": calculated_session_hash,
		"os": os_name,
		"engine_version": engine_info,
		"timestamp": Time.get_datetime_string_from_system()
	}
	
	_process_telemetry_payload("/api/session/start", initial_handshake)
	
	# D. Create runtime ticking timer loop programmatically
	operational_clock_timer = Timer.new()
	operational_clock_timer.wait_time = reporting_frequency_secs
	operational_clock_timer.autostart = true
	operational_clock_timer.timeout.connect(_on_diagnostic_loop_tick)
	add_child(operational_clock_timer)

func _on_diagnostic_loop_tick() -> void:
	var statistics_package = {
		"session_id": calculated_session_hash,
		"fps": Engine.get_frames_per_second(),
		"memory_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1024.0 / 1024.0,
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"timestamp": Time.get_datetime_string_from_system()
	}
	_process_telemetry_payload("/api/telemetry/tick", statistics_package)

func _process_telemetry_payload(target_route: String, payload_map: Dictionary) -> void:
	# ROUTE 1: Local Sandboxed Storage Fallback Mode
	if is_local_fallback_mode:
		# Log to Godot Console
		print("[EdgeVitals Debug Log] Route: %s | Data: %s" % [target_route, JSON.stringify(payload_map)])
		
		# Write append-style to a local file acting as a lightweight structured DB text log
		var file = FileAccess.open(local_log_file_path, FileAccess.READ_WRITE)
		if not file:
			file = FileAccess.open(local_log_file_path, FileAccess.WRITE)
		
		if file:
			file.seek_end()
			file.store_line(JSON.stringify({ "route": target_route, "payload": payload_map }))
			file.close()
		return
		
	# ROUTE 2: HTTP Live Network Transmission (unchanged)
	var networking_node = HTTPRequest.new()
	add_child(networking_node)
	
	networking_node.request_completed.connect(func(result, status_code, parsed_headers, body_bytes):
		if result != 0:
			var readable_error = "Network connection failed"
			if result == 2: readable_error = "Cannot connect to server"
			elif result == 3: readable_error = "Cannot resolve domain name"
			push_warning("[EdgeVitals] Network Failure on route %s: %s" % [target_route, readable_error])
			networking_node.queue_free()
			return

		if status_code in [200, 201]:
			pass 
		else:
			push_warning("[EdgeVitals] Unexpected HTTP Code (%d) on route %s." % [status_code, target_route])
			
		networking_node.queue_free()
	)
	
	var text_json = JSON.stringify(payload_map)
	var communication_headers = ["Content-Type: application/json"]
	var url = production_api_domain + target_route
	
	var error = networking_node.request(url, communication_headers, HTTPClient.METHOD_POST, text_json)
	if error != OK:
		push_error("[EdgeVitals] Engine Processing Exception Code: %d" % error)