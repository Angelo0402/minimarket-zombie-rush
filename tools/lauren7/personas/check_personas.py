#!/usr/bin/env python3
"""Check ejecutable de bot_personas (Lauren: check binario, prueba real).

  1. Misma seed = mismo resultado (replay determinista, §26).
  2. Greedy gasta más que casual y skilled (seed 42 y promedio 50 seeds).
  3. Skilled sobrevive >= casual (seed 42 y en las 50 seeds).
  4. Flags de curva rota disparan con casos sintéticos.
  5. Perros en 5/10/15 y boss en 11 en las filas de la simulación.

Uso: python3 check_personas.py   (exit 0 = PASS, 1 = FAIL)
"""
from __future__ import annotations

import sys
from statistics import mean

from bot_personas import Result, curve_flags, run_all

SEEDS = range(50)
failures: list[str] = []


def check(name: str, ok: bool, evidence: str) -> None:
    print(f"{'PASS' if ok else 'FAIL'}  {name}: {evidence}")
    if not ok:
        failures.append(name)


def fingerprint(results: list[Result]) -> str:
    return repr([(r.summary(), [vars(row) for row in r.rows]) for r in results])


def main() -> int:
    # 1. Determinismo / replay seed.
    a, b = run_all(seed=42), run_all(seed=42)
    check("misma seed = mismo resultado", fingerprint(a) == fingerprint(b),
          "seed 42 dos corridas idénticas (resumen + filas por ronda)")
    c = run_all(seed=43)
    check("seed distinta = resultado distinto", fingerprint(a) != fingerprint(c),
          "seed 42 vs 43 difieren")

    by_name = {r.persona: r for r in a}
    casual, greedy, skilled = by_name["casual"], by_name["greedy"], by_name["skilled"]

    # 2. Greedy gasta más.
    check("greedy gasta más (seed 42)",
          greedy.money_spent > casual.money_spent
          and greedy.money_spent > skilled.money_spent,
          f"greedy ${greedy.money_spent} > skilled ${skilled.money_spent} "
          f"> casual ${casual.money_spent}")
    runs = [run_all(seed=s) for s in SEEDS]
    avg_spent = {name: mean(r[i].money_spent for r in runs)
                 for i, name in enumerate(("casual", "greedy", "skilled"))}
    check("greedy gasta más (promedio 50 seeds)",
          avg_spent["greedy"] > avg_spent["casual"]
          and avg_spent["greedy"] > avg_spent["skilled"],
          ", ".join(f"{k} ${v:.0f}" for k, v in avg_spent.items()))

    # 3. Skilled sobrevive >= casual.
    check("skilled sobrevive >= casual (seed 42)",
          skilled.rounds_survived >= casual.rounds_survived,
          f"skilled {skilled.rounds_survived} rondas, casual {casual.rounds_survived}")
    wins = sum(1 for r in runs if r[2].rounds_survived >= r[0].rounds_survived)
    check("skilled sobrevive >= casual (50 seeds)", wins == len(runs),
          f"{wins}/{len(runs)} seeds")

    # 4. Flags de curva rota (sintético: no depende del balance actual).
    def fake(persona: str, death: int | None, min_hp: float) -> Result:
        return Result(persona=persona, seed=0,
                      rounds_survived=(death - 1) if death else 15,
                      death_round=death, deaths=1 if death else 0,
                      money_end=0, money_spent=0, money_earned=0,
                      kills=0, min_hp_pct=min_hp)

    flags = curve_flags([fake("casual", 5, 0.0), fake("skilled", None, 90.0)])
    check("flags curva rota disparan", len(flags) == 2, " | ".join(flags))
    flags = curve_flags([fake("casual", 12, 0.0), fake("skilled", None, 30.0)])
    check("sin flags en curva sana", flags == [], f"flags={flags}")

    # 5. Perros 5/10/15, boss 11 (skilled llega a todas en seed 42).
    kinds = {row.round: row.kind for row in skilled.rows}
    check("perros 5/10/15 y boss 11",
          kinds.get(5) == kinds.get(10) == kinds.get(15) == "dogs"
          and kinds.get(11) == "boss",
          f"r5={kinds.get(5)} r10={kinds.get(10)} r11={kinds.get(11)} r15={kinds.get(15)}")

    print(f"\n{'PASS' if not failures else 'FAIL'}: "
          f"{'todos los checks' if not failures else ', '.join(failures)}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
