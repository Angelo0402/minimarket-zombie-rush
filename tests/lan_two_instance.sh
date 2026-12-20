#!/usr/bin/env bash
# Two real Godot instances, LAN lobby (PRUEBA, bloque4 Sesion):
#  1) client joins by the host's local CODE  -> 2P lobby -> prep, both exit 0
#  2) client joins by IP:port asking for the host's character -> host
#     rejects character_taken, client auto-switches -> prep, both exit 0
#  3) bad code -> client fails fast (parse_bad_code), exit 1, no hang
#  4) unreachable LAN IP -> connect timeout/failure, exit 1, no hang
# Usage: GODOT=/path/to/godot bash tests/lan_two_instance.sh
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/workspace/minimarket/tools/Godot_v4.8-stable_linux.x86_64}"
TMP="$(mktemp -d /tmp/lan2p.XXXXXX)"
fails=0
note() { echo "LAN2P $*"; }
check() { # name condition(0=pass)
	if [ "$2" -eq 0 ]; then note "$1=PASS"; else note "$1=FAIL"; fails=$((fails + 1)); fi
}

run_pair() { # label join_arg extra_client_args...
	local label="$1" join_arg="$2"; shift 2
	rm -f "$TMP/announce.json" "$TMP/host.json" "$TMP/client.json"
	timeout 40 "$GODOT" --headless --path . res://coop/coop_lobby.tscn -- \
		--role=host --announce="$TMP/announce.json" --out="$TMP/host.json" \
		>"$TMP/host_$label.log" 2>&1 &
	local host_pid=$!
	for _ in $(seq 1 50); do [ -s "$TMP/announce.json" ] && python3 -c "import json,sys;sys.exit(0 if json.load(open(sys.argv[1])).get('code') else 1)" "$TMP/announce.json" 2>/dev/null && break; sleep 0.2; done
	if [ "$join_arg" = "@CODE@" ]; then
		join_arg="$(python3 -c "import json;print(json.load(open('$TMP/announce.json'))['code'])")"
		note "$label host_code=$join_arg"
	fi
	timeout 40 "$GODOT" --headless --path . res://coop/coop_lobby.tscn -- \
		--role=client --join="$join_arg" "$@" --out="$TMP/client.json" \
		>"$TMP/client_$label.log" 2>&1
	local client_exit=$?
	wait "$host_pid"; local host_exit=$?
	note "$label host_exit=$host_exit client_exit=$client_exit"
	python3 - "$TMP/host.json" "$TMP/client.json" <<'PY'
import json, sys
try:
    h, c = json.load(open(sys.argv[1])), json.load(open(sys.argv[2]))
except Exception as e:
    print("LAN2P json_error", e); sys.exit(1)
ok = (h.get("ok") and c.get("ok") and h.get("phase") == "prep" and c.get("phase") == "prep"
      and h.get("map_ready") and c.get("map_ready")
      and len(h.get("seats", [])) == 2 and h["seats"] == c["seats"]
      and len({s["character"] for s in h["seats"]}) == 2)
print("LAN2P seats=", [(s["character"], s["ready"]) for s in h.get("seats", [])],
      "client_character=", c.get("character"))
sys.exit(0 if ok else 1)
PY
	local json_ok=$?
	[ "$host_exit" -eq 0 ] && [ "$client_exit" -eq 0 ] && [ "$json_ok" -eq 0 ]
	check "$label" $?
}

run_pair join_by_code "@CODE@"
run_pair join_by_ip_dup_character "127.0.0.1:24567" --character=hero_a

timeout 20 "$GODOT" --headless --path . res://coop/coop_lobby.tscn -- \
	--role=client --join="ZZZZ" --out="$TMP/bad.json" >"$TMP/bad.log" 2>&1
bad_exit=$?
grep -q "parse_bad_code" "$TMP/bad.json" 2>/dev/null && [ "$bad_exit" -eq 1 ]
check bad_code_fails_fast $?

timeout 30 "$GODOT" --headless --path . res://coop/coop_lobby.tscn -- \
	--role=client --join="192.168.99.99" --out="$TMP/unreach.json" >"$TMP/unreach.log" 2>&1
unreach_exit=$?
grep -Eq "connect_timeout|connection_failed|create_client" "$TMP/unreach.json" 2>/dev/null && [ "$unreach_exit" -eq 1 ]
check unreachable_fails_no_hang $?

note "logs in $TMP"
note "fails=$fails"
exit "$fails"
