#!/usr/bin/env python3
"""Check rojo/verde de escenarios (Lauren: error repetido = check ejecutable).

Verde: scenarios.json real valida PASS.
Rojo: copias mutadas deben FALLAR (jefe fuera de la 11, perros fuera de 5/10/15,
$10/tabla cambiado). Si una mutacion pasa, el validador no sirve: exit 1.
Uso: python3 check_scenarios.py
"""
import copy
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from scenario_validate import validate  # noqa: E402

HERE = Path(__file__).parent


def mutate(data: dict, scenario_id: str, field: str, value) -> dict:
    bad = copy.deepcopy(data)
    for sc in bad["scenarios"]:
        if sc["id"] == scenario_id:
            sc[field] = value
    return bad


def main() -> int:
    data = json.loads((HERE / "scenarios.json").read_text(encoding="utf-8"))
    ok = True

    errors = validate(data)
    if errors:
        ok = False
        print("ROJO  json real deberia PASS y fallo:")
        for err in errors:
            print(f"      {err}")
    else:
        print(f"VERDE json real PASS ({len(data['scenarios'])} escenarios)")

    red_cases = [
        ("jefe en ronda 9 (debe ser 11)", mutate(data, "boss11", "wave", 9)),
        ("perros en ronda 6 (debe ser 5/10/15)", mutate(data, "perros5", "wave", 6)),
        ("tabla a $25 (debe ser $10)", {**copy.deepcopy(data),
         "rules_ref": {**data["rules_ref"], "board_value": 25}}),
    ]
    for label, bad in red_cases:
        errs = validate(bad)
        if errs:
            print(f"VERDE mutacion rechazada: {label} -> {errs[0]}")
        else:
            ok = False
            print(f"ROJO  mutacion ACEPTADA (mal): {label}")

    print("PASS check_scenarios" if ok else "FAIL check_scenarios")
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
