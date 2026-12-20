extends RefCounted
## LAN join target parsing (PRUEBA, bloque4 Sesion). Pure logic, no transport.
## Player types either the host LAN IP (192.168.1.20, optional :port) or the
## short local code the host screen shows (XXXX-XXXX). The code packs the
## IPv4 + port offset into 8 Crockford base32 chars, so it only works on
## the same Wi-Fi/LAN -- it is NOT internet matchmaking and carries no secret.
## Public IPs are rejected: this entry point is local-network only.

const DEFAULT_PORT := 24567
const CODE_PORT_SPAN := 256 # code encodes DEFAULT_PORT..DEFAULT_PORT+255
const ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ" # Crockford, no I/L/O/U

static func valid_ipv4(text: String) -> bool:
	var parts := text.split(".")
	if parts.size() != 4:
		return false
	for p in parts:
		if p.is_empty() or p.length() > 3 or not p.is_valid_int():
			return false
		# Reject signs/spaces is_valid_int tolerates ("+1", " 1").
		for c in p:
			if c < "0" or c > "9":
				return false
		if int(p) > 255:
			return false
	return true

static func ipv4_to_int(text: String) -> int:
	var v := 0
	for p in text.split("."):
		v = (v << 8) | int(p)
	return v

static func int_to_ipv4(v: int) -> String:
	return "%d.%d.%d.%d" % [(v >> 24) & 255, (v >> 16) & 255, (v >> 8) & 255, v & 255]

## Private / loopback / link-local only. Public = not a LAN join.
static func is_local_ipv4(text: String) -> bool:
	if not valid_ipv4(text):
		return false
	var p := text.split(".")
	var a := int(p[0])
	var b := int(p[1])
	if a == 10 or a == 127:
		return true
	if a == 192 and b == 168:
		return true
	if a == 172 and b >= 16 and b <= 31:
		return true
	if a == 169 and b == 254:
		return true
	return false

static func make_code(ip: String, port: int = DEFAULT_PORT) -> String:
	if not is_local_ipv4(ip):
		return ""
	var offset := port - DEFAULT_PORT
	if offset < 0 or offset >= CODE_PORT_SPAN:
		return ""
	var value := (ipv4_to_int(ip) << 8) | offset
	var chars := ""
	for i in range(7, -1, -1):
		chars += ALPHABET[(value >> (i * 5)) & 31]
	return chars.substr(0, 4) + "-" + chars.substr(4, 4)

## Returns {} when the text is not a well-formed local code.
static func decode_code(text: String) -> Dictionary:
	var clean := text.strip_edges().to_upper().replace("-", "").replace(" ", "")
	clean = clean.replace("O", "0").replace("I", "1").replace("L", "1")
	if clean.length() != 8:
		return {}
	var value := 0
	for c in clean:
		var idx := ALPHABET.find(c)
		if idx < 0:
			return {}
		value = (value << 5) | idx
	var ip := int_to_ipv4(value >> 8)
	var port := DEFAULT_PORT + (value & 255)
	if not is_local_ipv4(ip):
		return {}
	return {"host": ip, "port": port}

static func _fail(error: String) -> Dictionary:
	return {"ok": false, "error": error, "host": "", "port": 0, "url": "", "kind": ""}

static func _ok(host: String, port: int, kind: String) -> Dictionary:
	return {"ok": true, "error": "", "host": host, "port": port,
		"url": "ws://%s:%d" % [host, port], "kind": kind}

## Accepts: "192.168.1.20", "192.168.1.20:24567", "ws://192.168.1.20:24567",
## "localhost", "host.local", or a local code "XXXX-XXXX" (dash optional).
static func parse_target(raw: String) -> Dictionary:
	var text := raw.strip_edges()
	if text.is_empty():
		return _fail("empty")
	var lower := text.to_lower()
	if lower.begins_with("wss://"):
		return _fail("tls_not_supported")
	if lower.begins_with("ws://"):
		text = text.substr(5).trim_suffix("/")
	elif text.contains("://"):
		return _fail("bad_scheme")
	if lower == "localhost":
		return _ok("127.0.0.1", DEFAULT_PORT, "ip")
	# Local code first: 8 base32 chars, no dots/colons. A mistyped code that
	# decodes to a public IP falls through and fails as bad input below.
	if not text.contains(".") and not text.contains(":"):
		var decoded := decode_code(text)
		if not decoded.is_empty():
			return _ok(String(decoded["host"]), int(decoded["port"]), "code")
		return _fail("bad_code")
	var host := text
	var port := DEFAULT_PORT
	var colon := text.rfind(":")
	if colon >= 0:
		var port_text := text.substr(colon + 1)
		if port_text.is_empty() or not port_text.is_valid_int():
			return _fail("bad_port")
		for c in port_text:
			if c < "0" or c > "9":
				return _fail("bad_port")
		port = int(port_text)
		host = text.substr(0, colon)
	if port < 1024 or port > 65535:
		return _fail("bad_port")
	host = host.to_lower()
	if host == "localhost":
		return _ok("127.0.0.1", port, "ip")
	if valid_ipv4(host):
		if not is_local_ipv4(host):
			return _fail("not_lan")
		# Normalize (drops leading zeros) so the URL is canonical.
		return _ok(int_to_ipv4(ipv4_to_int(host)), port, "ip")
	if host.ends_with(".local") and host.length() > 6:
		for c in host:
			if not ((c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "-" or c == "."):
				return _fail("bad_host")
		return _ok(host, port, "hostname")
	return _fail("bad_ip")

## This device's LAN IPv4s, best first (192.168 > 10 > 172.16/12 > link-local).
static func local_lan_addresses() -> Array[String]:
	var scored: Array = []
	for addr in IP.get_local_addresses():
		var s := String(addr)
		if not valid_ipv4(s) or s.begins_with("127."):
			continue
		var score := 9
		if s.begins_with("192.168."):
			score = 0
		elif s.begins_with("10."):
			score = 1
		elif is_local_ipv4(s) and not s.begins_with("169.254."):
			score = 2
		elif s.begins_with("169.254."):
			score = 3
		else:
			continue
		scored.append([score, s])
	scored.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and String(x[1]) < String(y[1])))
	var out: Array[String] = []
	for e in scored:
		if not out.has(String(e[1])):
			out.append(String(e[1]))
	return out

static func best_lan_ip() -> String:
	var addrs := local_lan_addresses()
	return addrs[0] if not addrs.is_empty() else ""
