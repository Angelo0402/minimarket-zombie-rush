#!/usr/bin/env python3
"""Valida scenarios.json contra las reglas de Angelo (Minimarket).

Reglas:
- $10 por tabla reparada (rules_ref.board_value == 10)
- Perros solo en rondas 5/10/15; todo escenario kind=dogs va en una de esas
- Jefe solo en ronda 11; todo escenario kind=boss va en la 11
- Escenarios requeridos presentes, ids unicos, campos wave/money/weapons/doors/notes
Uso: python3 scenario_validate.py [ruta.json]  (exit 0 = PASS, 1 = FAIL)
"""
import json
import sys
from pathlib import Path

DOG_WAVES = [5, 10, 15]
BOSS_WAVE = 11
BOARD_VALUE = 10
REQUIRED_IDS = {"ronda1", "perros5", "perros10", "boss11", "rush_dinero", "revive_coop"}
REQUIRED_FIELDS = {"id", "name", "kind", "wave", "money", "weapons", "doors", "notes"}


def validate(data: dict) -> list[str]:
    errors: list[str] = []

    rules = data.get("rules_ref", {})
    if rules.get("board_value") != BOARD_VALUE:
        errors.append(f"rules_ref.board_value debe ser {BOARD_VALUE} ($10/tabla), es {rules.get('board_value')!r}")
    if rules.get("dog_waves") != DOG_WAVES:
        errors.append(f"rules_ref.dog_waves debe ser {DOG_WAVES}, es {rules.get('dog_waves')!r}")
    if rules.get("boss_wave") != BOSS_WAVE:
        errors.append(f"rules_ref.boss_wave debe ser {BOSS_WAVE}, es {rules.get('boss_wave')!r}")

    scenarios = data.get("scenarios")
    if not isinstance(scenarios, list) or not scenarios:
        return errors + ["scenarios debe ser una lista no vacia"]

    seen: set[str] = set()
    for sc in scenarios:
        sid = sc.get("id", "<sin id>")
        missing = REQUIRED_FIELDS - set(sc)
        if missing:
            errors.append(f"{sid}: faltan campos {sorted(missing)}")
            continue
        if sid in seen:
            errors.append(f"{sid}: id duplicado")
        seen.add(sid)
        wave, money = sc["wave"], sc["money"]
        if not isinstance(wave, int) or wave < 1:
            errors.append(f"{sid}: wave debe ser entero >= 1, es {wave!r}")
            continue
        if not isinstance(money, int) or money < 0:
            errors.append(f"{sid}: money debe ser entero >= 0, es {money!r}")
        for field in ("weapons", "doors"):
            if not isinstance(sc[field], list) or not all(isinstance(x, str) for x in sc[field]):
                errors.append(f"{sid}: {field} debe ser lista de strings")
        if not isinstance(sc["notes"], str) or not sc["notes"].strip():
            errors.append(f"{sid}: notes vacio")

        kind = sc["kind"]
        if kind == "dogs" and wave not in DOG_WAVES:
            errors.append(f"{sid}: perros solo en rondas {DOG_WAVES}, esta en {wave}")
        if kind == "boss" and wave != BOSS_WAVE:
            errors.append(f"{sid}: jefe solo en ronda {BOSS_WAVE}, esta en {wave}")
        if wave in DOG_WAVES and kind != "dogs":
            errors.append(f"{sid}: ronda {wave} es de perros, kind debe ser 'dogs' (es {kind!r})")
        if wave == BOSS_WAVE and kind != "boss":
            errors.append(f"{sid}: ronda {BOSS_WAVE} es de jefe, kind debe ser 'boss' (es {kind!r})")

    missing_ids = REQUIRED_IDS - seen
    if missing_ids:
        errors.append(f"faltan escenarios requeridos: {sorted(missing_ids)}")
    return errors


def main(argv: list[str]) -> int:
    path = Path(argv[1]) if len(argv) > 1 else Path(__file__).with_name("scenarios.json")
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001 - reportar y fallar, no tragar
        print(f"FAIL {path}: no se pudo leer/parsear: {exc}")
        return 1
    errors = validate(data)
    if errors:
        for err in errors:
            print(f"FAIL {err}")
        return 1
    print(f"PASS {path}: {len(data['scenarios'])} escenarios, reglas Angelo OK "
          f"(perros {DOG_WAVES}, jefe {BOSS_WAVE}, ${BOARD_VALUE}/tabla)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
