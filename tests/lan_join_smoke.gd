extends SceneTree
## LAN join parse/code smoke (PRUEBA): IP, IP:port, ws://, localhost,
## .local hostname, local code round-trip (incl. port offset + typo
## normalization), public IP / bad input rejected, LAN address listing.
const Lan := preload("res://coop/lan_join.gd")
var fails: Array[String] = []

func check(name: String, cond: bool) -> void:
	print("LANJOIN ", name, "=", cond)
	if not cond:
		fails.append(name)

func _initialize() -> void:
	var a: Dictionary = Lan.parse_target("192.168.1.20")
	check("ip_default_port", a["ok"] and a["host"] == "192.168.1.20" and a["port"] == 24567 and a["url"] == "ws://192.168.1.20:24567" and a["kind"] == "ip")
	var b: Dictionary = Lan.parse_target(" 10.0.0.5:25000 ")
	check("ip_port_trim", b["ok"] and b["host"] == "10.0.0.5" and b["port"] == 25000)
	var c: Dictionary = Lan.parse_target("ws://172.16.3.9:24567/")
	check("ws_url", c["ok"] and c["host"] == "172.16.3.9" and c["port"] == 24567)
	var d: Dictionary = Lan.parse_target("localhost")
	check("localhost_loopback", d["ok"] and d["host"] == "127.0.0.1")
	var e: Dictionary = Lan.parse_target("Galaxy-S24.local")
	check("mdns_local", e["ok"] and e["host"] == "galaxy-s24.local" and e["kind"] == "hostname")
	check("leading_zeros_normalized", Lan.parse_target("192.168.001.020")["host"] == "192.168.1.20")
	# Rejections: public IP is not a LAN join, garbage never connects.
	check("public_ip_rejected", Lan.parse_target("8.8.8.8")["error"] == "not_lan")
	check("empty_rejected", Lan.parse_target("  ")["error"] == "empty")
	check("bad_ip_rejected", Lan.parse_target("192.168.1.999")["error"] == "bad_ip")
	check("bad_port_rejected", Lan.parse_target("192.168.1.20:80")["error"] == "bad_port")
	check("bad_scheme_rejected", Lan.parse_target("http://192.168.1.20")["error"] == "bad_scheme")
	check("wss_rejected", Lan.parse_target("wss://192.168.1.20")["error"] == "tls_not_supported")
	check("short_code_rejected", Lan.parse_target("AB12")["error"] == "bad_code")
	# Code round-trip across LAN ranges + port offset.
	for ip in ["192.168.1.20", "10.20.30.40", "172.31.255.254", "127.0.0.1"]:
		var code: String = Lan.make_code(ip)
		var back: Dictionary = Lan.parse_target(code)
		check("code_roundtrip_" + ip, code.length() == 9 and code[4] == "-" and back["ok"] and back["host"] == ip and back["port"] == 24567 and back["kind"] == "code")
	var off: Dictionary = Lan.parse_target(Lan.make_code("192.168.0.7", 24567 + 42))
	check("code_port_offset", off["ok"] and off["port"] == 24609)
	check("code_no_dash_lower", Lan.parse_target(Lan.make_code("192.168.1.20").replace("-", "").to_lower())["host"] == "192.168.1.20")
	check("code_public_ip_never_made", Lan.make_code("8.8.8.8") == "")
	check("code_port_out_of_span", Lan.make_code("192.168.1.20", 30000) == "")
	# O/0 and I/1 typos normalize to the same target.
	var code2: String = Lan.make_code("192.168.1.20")
	check("code_typo_normalized", Lan.parse_target(code2.replace("0", "O").replace("1", "I"))["host"] == "192.168.1.20")
	# Local listing: only private IPv4, never loopback/public, best is first.
	var addrs: Array = Lan.local_lan_addresses()
	var clean := true
	for s in addrs:
		if not Lan.is_local_ipv4(String(s)) or String(s).begins_with("127."):
			clean = false
	check("local_addrs_private_only", clean)
	check("best_lan_ip_consistent", Lan.best_lan_ip() == (String(addrs[0]) if not addrs.is_empty() else ""))
	print("LANJOIN local_addrs=", addrs)
	print("LANJOIN SMOKE fails=", fails)
	quit(0 if fails.is_empty() else 1)
