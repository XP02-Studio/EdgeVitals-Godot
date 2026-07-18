extends Node
class_name EdgeVitals

# Blank by default so developers specify their own backend Cloudflare Worker URL in the Inspector panel
@export var production_api_domain: String = ""
@export var reporting_frequency_secs: float = 5.0 

var calculated_session_hash: String
var operational_clock_timer: Timer

func _ready() -> void:
	print("[EdgeVitals] Initialize: Initializing performance telemetry subsystem...")
	
	# Validate URL configuration format slightly to prevent silent pipeline drops
	if production_api_domain.is_empty() or not production_api_domain.begins_with("http"):
		push_error("[EdgeVitals] Configuration Error: 'production_api_domain' is invalid or blank. Telemetry tracking will remain inactive.")
		return

	# A. Generate unique tracking session hash
	calculated_session_hash = str(randi()) + "_" + str(Time.get_unix_time_from_system())
	
	# B. Safely build and fire the handshake payload
	var os_name = OS.get_name()
	var engine_info = Engine.get_version_info()["string"]
	
	_transmit_telemetry_payload("/api/session/start", {
		"session_id": calculated_session_hash,
		"os": os_name,
		"engine_version": engine_info
	})
	
	# C. Create runtime ticking timer loop programmatically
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
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	}
	_transmit_telemetry_payload("/api/telemetry/tick", statistics_package)

func _transmit_telemetry_payload(target_route: String, payload_map: Dictionary) -> void:
	var networking_node = HTTPRequest.new()
	add_child(networking_node)
	
	networking_node.request_completed.connect(func(result, status_code, parsed_headers, body_bytes):
		# Catch engine-level network failures (No internet access, wrong routing domains)
		if result != 0: # 0 represents HTTPRequest.RESULT_SUCCESS inside the engine runtime environment
			var readable_error = "Network connection failed"
			if result == 1: readable_error = "Chunk delta error"
			elif result == 2: readable_error = "Cannot connect to server (Check internet link or URL domain configuration)"
			elif result == 3: readable_error = "Cannot resolve domain name (DNS endpoint structure lookup failed)"
			elif result == 4: readable_error = "Connection error lost mid-transit"
			elif result == 5: readable_error = "SSL Handshake verification validation failed"
			elif result == 6: readable_error = "Request connection timed out"
			
			push_warning("[EdgeVitals] Network Failure on route %s: %s" % [target_route, readable_error])
			networking_node.queue_free()
			return

		# Evaluate explicit API Server HTTP Response codes
		if status_code == 200 or status_code == 201:
			pass # Silent success to maintain clean console environments for developers
		elif status_code == 404:
			push_error("[EdgeVitals] API Endpoint Error: Target route '%s' was not resolved by the server (404)." % target_route)
		elif status_code == 500:
			var backend_response = body_bytes.get_string_from_utf8()
			push_error("[EdgeVitals] Server Internal Error (500) on route %s. Error Trace: %s" % [target_route, backend_response])
		else:
			push_warning("[EdgeVitals] Unexpected HTTP Code Response Variant (%d) intercepted on route %s." % [status_code, target_route])
			
		networking_node.queue_free()
	)
	
	var text_json = JSON.stringify(payload_map)
	var communication_headers = ["Content-Type: application/json"]
	var url = production_api_domain + target_route
	
	var error = networking_node.request(url, communication_headers, HTTPClient.METHOD_POST, text_json)
	if error != OK:
		push_error("[EdgeVitals] Engine Processing Exception: Could not initialize or bind HTTPRequest node architecture. System Code: %d" % error)