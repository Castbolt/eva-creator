class_name EvaMcpHttpServer
extends Node

const DEFAULT_PORT: int = 18765
const BIND_HOST: String = "127.0.0.1"
const MAX_BODY_BYTES: int = 1048576
const MAX_HEADER_BYTES: int = 16384
const PEER_TIMEOUT_MSEC: int = 5000

var _server: TCPServer = null
var _port: int = DEFAULT_PORT
var _running: bool = false
var _router: EvaMcpRouter = null
var _peers: Array[StreamPeerTCP] = []
var _peer_buffers: Array[PackedByteArray] = []
var _peer_started_msec: Array[int] = []


func set_router(router: EvaMcpRouter) -> void:
	_router = router


func is_running() -> bool:
	return _running


func get_port() -> int:
	return _port


func start(port: int = DEFAULT_PORT) -> Error:
	stop()
	if port < 1 or port > 65535:
		return ERR_INVALID_PARAMETER
	var srv: TCPServer = TCPServer.new()
	var err: Error = srv.listen(port, BIND_HOST)
	if err != OK:
		return err
	_server = srv
	_port = port
	_running = true
	return OK


func stop() -> void:
	for peer: StreamPeerTCP in _peers:
		if peer != null:
			peer.disconnect_from_host()
	_peers.clear()
	_peer_buffers.clear()
	_peer_started_msec.clear()
	if _server != null:
		_server.stop()
		_server = null
	_running = false


func _exit_tree() -> void:
	stop()


func _process(_delta: float) -> void:
	poll()


func poll() -> void:
	if not _running or _server == null:
		return

	while _server.is_connection_available():
		var client: StreamPeerTCP = _server.take_connection()
		if client != null:
			client.set_no_delay(true)
			_peers.append(client)
			_peer_buffers.append(PackedByteArray())
			_peer_started_msec.append(Time.get_ticks_msec())

	var now_ms: int = Time.get_ticks_msec()
	for i: int in range(_peers.size() - 1, -1, -1):
		var peer: StreamPeerTCP = _peers[i]
		var err_poll: Error = peer.poll()
		var status: StreamPeerTCP.Status = peer.get_status()
		if (
			err_poll != OK or status == StreamPeerTCP.STATUS_ERROR
			or status == StreamPeerTCP.STATUS_NONE
		):
			_remove_peer(i)
			continue
		if status != StreamPeerTCP.STATUS_CONNECTED:
			if now_ms - _peer_started_msec[i] > PEER_TIMEOUT_MSEC:
				_remove_peer(i)
			continue

		var avail: int = peer.get_available_bytes()
		if avail > 0:
			var chunk_cap: int = mini(avail, MAX_BODY_BYTES + MAX_HEADER_BYTES + 1024)
			var res: Array = peer.get_data(chunk_cap)
			if (
				res.size() == 2 and typeof(res[0]) == TYPE_INT
				and typeof(res[1]) == TYPE_PACKED_BYTE_ARRAY
			):
				var read_err: int = res[0]
				if read_err == OK:
					var chunk: PackedByteArray = res[1]
					var buf: PackedByteArray = _peer_buffers[i]
					buf.append_array(chunk)
					_peer_buffers[i] = buf

		var handled: bool = _try_process_peer(i)
		if handled:
			_remove_peer(i)
		elif now_ms - _peer_started_msec[i] > PEER_TIMEOUT_MSEC:
			_send_http_response(
				peer,
				408,
				"Request Timeout",
				"application/json; charset=utf-8",
				"{\"error\":\"Request timeout\"}",
			)
			_remove_peer(i)


func _remove_peer(idx: int) -> void:
	if idx < 0 or idx >= _peers.size():
		return
	var peer: StreamPeerTCP = _peers[idx]
	if peer != null:
		peer.disconnect_from_host()
	_peers.remove_at(idx)
	_peer_buffers.remove_at(idx)
	_peer_started_msec.remove_at(idx)


func _try_process_peer(idx: int) -> bool:
	var peer: StreamPeerTCP = _peers[idx]
	var buf: PackedByteArray = _peer_buffers[idx]
	var header_end: int = _find_header_end(buf)
	if header_end < 0:
		if buf.size() > MAX_HEADER_BYTES:
			_send_http_response(
				peer,
				431,
				"Request Header Fields Too Large",
				"application/json; charset=utf-8",
				"{\"error\":\"Headers exceed limit\"}",
			)
			return true
		return false

	if header_end > MAX_HEADER_BYTES:
		_send_http_response(
			peer,
			431,
			"Request Header Fields Too Large",
			"application/json; charset=utf-8",
			"{\"error\":\"Headers exceed limit\"}",
		)
		return true

	var header_text: String = buf.slice(0, header_end).get_string_from_utf8()
	var lines: PackedStringArray = header_text.split("\r\n")
	if lines.is_empty():
		_send_http_response(
			peer,
			400,
			"Bad Request",
			"application/json; charset=utf-8",
			"{\"error\":\"Empty HTTP request\"}",
		)
		return true

	var req_parts: PackedStringArray = lines[0].split(" ", false)
	if req_parts.size() < 2:
		_send_http_response(
			peer,
			400,
			"Bad Request",
			"application/json; charset=utf-8",
			"{\"error\":\"Malformed request line\"}",
		)
		return true

	var method: String = req_parts[0].strip_edges().to_upper()
	var target: String = req_parts[1].strip_edges()
	var q_idx: int = target.find("?")
	var path: String = target.substr(0, q_idx) if q_idx >= 0 else target

	var headers: Dictionary[String, String] = { }
	for l_idx: int in range(1, lines.size()):
		var line: String = lines[l_idx]
		var colon: int = line.find(":")
		if colon > 0:
			var hk: String = line.substr(0, colon).strip_edges().to_lower()
			var hv: String = line.substr(colon + 1).strip_edges()
			headers[hk] = hv

	# Anti-DNS-rebinding Host and Origin checks
	var host_hdr: String = headers["host"] if headers.has("host") else ""
	if not is_allowed_host(host_hdr):
		_send_http_response(
			peer,
			403,
			"Forbidden",
			"application/json; charset=utf-8",
			"{\"error\":\"Forbidden Host header\"}",
		)
		return true

	if headers.has("origin") and not headers["origin"].is_empty():
		if not is_allowed_origin(headers["origin"]):
			_send_http_response(
				peer,
				403,
				"Forbidden",
				"application/json; charset=utf-8",
				"{\"error\":\"Forbidden Origin header\"}",
			)
			return true

	var content_length: int = 0
	if headers.has("content-length"):
		var raw_len: String = headers["content-length"].strip_edges()
		if not raw_len.is_valid_int():
			_send_http_response(
				peer,
				400,
				"Bad Request",
				"application/json; charset=utf-8",
				"{\"error\":\"Invalid Content-Length\"}",
			)
			return true
		content_length = raw_len.to_int()
		if content_length < 0:
			_send_http_response(
				peer,
				400,
				"Bad Request",
				"application/json; charset=utf-8",
				"{\"error\":\"Negative Content-Length\"}",
			)
			return true
		if content_length > MAX_BODY_BYTES:
			_send_http_response(
				peer,
				413,
				"Payload Too Large",
				"application/json; charset=utf-8",
				"{\"error\":\"Request body exceeds 1 MiB limit\"}",
			)
			return true

	var body_start: int = header_end + 4
	var received_body: int = buf.size() - body_start
	if received_body > MAX_BODY_BYTES:
		_send_http_response(
			peer,
			413,
			"Payload Too Large",
			"application/json; charset=utf-8",
			"{\"error\":\"Request body exceeds 1 MiB limit\"}",
		)
		return true
	if received_body < content_length:
		return false

	var body_bytes: PackedByteArray = (
		buf.slice(body_start, body_start + content_length)
		if content_length > 0
		else PackedByteArray()
	)
	var body_text: String = body_bytes.get_string_from_utf8()

	_dispatch_http(peer, method, path, body_text)
	return true


func _dispatch_http(peer: StreamPeerTCP, method: String, path: String, body_text: String) -> void:
	if path == "/health":
		if method != "GET":
			_send_http_response(
				peer,
				405,
				"Method Not Allowed",
				"application/json; charset=utf-8",
				"{\"error\":\"Method not allowed\"}",
			)
			return
		var health: Dictionary = {
			"ok": true,
			"name": EvaMcpRouter.SERVER_NAME,
			"version": EvaMcpRouter.SERVER_VERSION,
			"port": _port,
		}
		_send_http_response(
			peer,
			200,
			"OK",
			"application/json; charset=utf-8",
			JSON.stringify(health),
		)
		return

	if path == "/mcp":
		if method == "OPTIONS":
			_send_http_response(peer, 204, "No Content", "text/plain", "")
			return
		if method != "POST":
			_send_http_response(
				peer,
				405,
				"Method Not Allowed",
				"application/json; charset=utf-8",
				"{\"error\":\"Use POST for /mcp\"}",
			)
			return
		if _router == null:
			_send_http_response(
				peer,
				503,
				"Service Unavailable",
				"application/json; charset=utf-8",
				"{\"error\":\"MCP router not attached\"}",
			)
			return
		var rpc_res: Dictionary = _router.handle_json_rpc(body_text)
		var status_code: int = EvaJsonUtil.get_int(rpc_res, "status", 200)
		var resp_body: String = EvaJsonUtil.get_str(rpc_res, "body", "")
		_send_http_response(
			peer,
			status_code,
			_status_reason(status_code),
			"application/json; charset=utf-8" if not resp_body.is_empty() else "text/plain",
			resp_body,
		)
		return

	_send_http_response(
		peer,
		404,
		"Not Found",
		"application/json; charset=utf-8",
		"{\"error\":\"Not found\"}",
	)


func _send_http_response(
	peer: StreamPeerTCP,
	status_code: int,
	reason: String,
	content_type: String,
	body_text: String,
) -> void:
	var body_bytes: PackedByteArray = body_text.to_utf8_buffer()
	var header: String = (
		"HTTP/1.1 %d %s\r\n" % [status_code, reason] + "Content-Type: %s\r\n" % content_type
		+ "Content-Length: %d\r\n" % body_bytes.size()
		+ "Cache-Control: no-store\r\n" + "Connection: close\r\n" + "\r\n"
	)
	var packet: PackedByteArray = header.to_utf8_buffer()
	packet.append_array(body_bytes)
	var _err: Error = peer.put_data(packet)


static func is_allowed_host(host_header: String) -> bool:
	var h: String = host_header.strip_edges().to_lower()
	if h.is_empty():
		return false
	if h == "127.0.0.1" or h == "localhost" or h == "[::1]":
		return true
	if h.begins_with("127.0.0.1:"):
		return _is_valid_port_str(h.substr(10))
	if h.begins_with("localhost:"):
		return _is_valid_port_str(h.substr(10))
	if h.begins_with("[::1]:"):
		return _is_valid_port_str(h.substr(6))
	return false


static func is_allowed_origin(origin_header: String) -> bool:
	var orig: String = origin_header.strip_edges().to_lower()
	if orig.is_empty():
		return true
	var rest: String = ""
	if orig.begins_with("http://"):
		rest = orig.substr(7)
	elif orig.begins_with("https://"):
		rest = orig.substr(8)
	else:
		return false
	if rest.ends_with("/"):
		rest = rest.substr(0, rest.length() - 1)
	if rest.contains("/") or rest.contains("@"):
		return false
	return is_allowed_host(rest)


static func _is_valid_port_str(port_s: String) -> bool:
	if port_s.is_empty() or not port_s.is_valid_int():
		return false
	for i: int in range(port_s.length()):
		var c: int = port_s.unicode_at(i)
		if c < 48 or c > 57:
			return false
	var p: int = port_s.to_int()
	return p >= 1 and p <= 65535


static func _find_header_end(buf: PackedByteArray) -> int:
	var limit: int = buf.size() - 3
	for i: int in range(maxi(0, limit)):
		if buf[i] == 13 and buf[i + 1] == 10 and buf[i + 2] == 13 and buf[i + 3] == 10:
			return i
	return -1


static func _status_reason(code: int) -> String:
	match code:
		200:
			return "OK"
		202:
			return "Accepted"
		204:
			return "No Content"
		400:
			return "Bad Request"
		403:
			return "Forbidden"
		404:
			return "Not Found"
		405:
			return "Method Not Allowed"
		408:
			return "Request Timeout"
		413:
			return "Payload Too Large"
		431:
			return "Request Header Fields Too Large"
		503:
			return "Service Unavailable"
		_:
			return "Error"
