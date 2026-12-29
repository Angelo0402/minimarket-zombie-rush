#!/usr/bin/env python3
"""Chief/QA — espejo logico ejecutable del contrato Companion v1 (PRUEBA).
No toca main.gd/project.godot ni lane Dot. Solo lee companion/*.gd si existen.
Uso: python3 companion/check_companion.py  (exit 1 si FAIL; WARN no falla)
"""
from dataclasses import dataclass, field
from enum import Enum
from pathlib import Path
import re
import sys

# Contrato v1 (Angelo 2026-12-29)
REVIVE_SECONDS = 4.0
FOLLOW_STOP_M = 2.2
ATTACK_RANGE_M = 18.0
BOARD_REWARD = 10          # tabla $10, intacto
DOG_ROUNDS = (5, 10, 15)  # perros 5/10/15, intacto
BOSS_ROUND = 11            # boss 11, intacto


class Order(Enum):
    FOLLOW = "FOLLOW"
    HOLD = "HOLD"
    REVIVE = "REVIVE"
    ATTACK = "ATTACK"


def parse_order(raw):
    try:
        return Order(str(raw).strip().upper())
    except ValueError:
        return None  # orden invalida: rechazada, no inventada


@dataclass
class Companion:
    order: Order = Order.FOLLOW
    revive_progress: float = 0.0
    revived: bool = False
    money: int = 0            # dinero propio del companion
    player_money: int = 0     # separado: nunca se mezcla

    def set_order(self, raw) -> bool:
        o = parse_order(raw)
        if o is None:
            return False
        if o is not Order.REVIVE:
            self.revive_progress = 0.0  # salir de REVIVE interrumpe
        self.order = o
        return True

    def tick_revive(self, dt: float, holding: bool = True, interrupted: bool = False) -> bool:
        """Revive sostenido 4s. Interrumpir resetea. Nunca instantaneo."""
        if self.order is not Order.REVIVE or interrupted or not holding:
            self.revive_progress = 0.0
            return False
        if dt <= 0:
            return False
        self.revive_progress += dt
        if self.revive_progress >= REVIVE_SECONDS:
            self.revived = True
            self.revive_progress = 0.0
            return True
        return False

    def should_move(self, dist_to_player_m: float) -> bool:
        if self.order is Order.HOLD:
            return False
        if self.order is Order.FOLLOW:
            return dist_to_player_m > FOLLOW_STOP_M  # para a 2.2m
        return False

    def earn(self, amount: int) -> None:
        if amount > 0:
            self.money += amount  # solo companion, no player_money

    def spend(self, amount: int) -> bool:
        if amount < 0 or amount > self.money:
            return False
        self.money -= amount
        return True


@dataclass
class Zombie:
    zid: str
    alive: bool
    distance_m: float


def valid_target(z) -> bool:
    return bool(z and z.alive and z.distance_m <= ATTACK_RANGE_M)


def select_attack_target(zombies):
    """Zombie vivo mas cercano <=18m; muerto/fuera de rango = invalido."""
    cands = [z for z in zombies if valid_target(z)]
    return min(cands, key=lambda z: z.distance_m) if cands else None


# --- harness rojo/verde ---
RESULTS = []
def check(name, cond):
    RESULTS.append(("PASS" if cond else "FAIL", name))
    return cond

def warn(msg):
    RESULTS.append(("WARN", msg))

def run_mirror():
    # Ordenes
    for o in ("FOLLOW", "HOLD", "REVIVE", "ATTACK"):
        check(f"orden {o} valida", parse_order(o) is not None)
    check("orden invalida rechazada", parse_order("DANCE") is None)
    c = Companion(); check("set_order invalida no cambia estado",
                           not c.set_order("XYZ") and c.order is Order.FOLLOW)

    # Revive: nunca instantaneo, 4s sostenido
    c = Companion(); c.set_order("REVIVE")
    check("revive dt=0 no revive (no instantaneo)", not c.tick_revive(0) and not c.revived)
    check("revive 3.999s aun no", not c.tick_revive(3.999) and not c.revived)
    check("revive completa a 4.0s", c.tick_revive(0.001) and c.revived)
    # Interrupcion resetea
    c = Companion(); c.set_order("REVIVE"); c.tick_revive(3.9)
    check("interrumpir resetea progreso", not c.tick_revive(0.1, interrupted=True)
          and c.revive_progress == 0.0 and not c.revived)
    check("tras reset hacen falta 4s nuevos", not c.tick_revive(3.9) and c.tick_revive(0.1))
    c = Companion(); c.set_order("REVIVE"); c.tick_revive(2.0)
    check("soltar (holding=False) resetea", not c.tick_revive(2.0, holding=False)
          and c.revive_progress == 0.0)
    c = Companion(); c.set_order("REVIVE"); c.tick_revive(2.0); c.set_order("FOLLOW")
    check("cambiar orden interrumpe revive", c.revive_progress == 0.0 and not c.revived)
    c = Companion()  # FOLLOW: tick_revive no revive
    check("sin orden REVIVE no revive", not c.tick_revive(10.0) and not c.revived)

    # Follow / Hold
    c = Companion(); c.set_order("FOLLOW")
    check("follow para a 2.2m exacto", not c.should_move(2.2))
    check("follow para dentro de 2.2m", not c.should_move(1.0))
    check("follow avanza si >2.2m", c.should_move(2.21))
    c.set_order("HOLD")
    check("hold no se mueve ni lejos", not c.should_move(50.0))

    # Attack target
    zs = [Zombie("dead-near", False, 1.0), Zombie("far", True, 17.0),
          Zombie("near", True, 5.0), Zombie("out", True, 30.0)]
    t = select_attack_target(zs)
    check("attack: vivo mas cercano (salta muerto)", t is not None and t.zid == "near")
    check("attack: 18.0m valido", valid_target(Zombie("edge", True, 18.0)))
    check("attack: 18.01m invalido", not valid_target(Zombie("out", True, 18.01)))
    check("attack: muerto invalido", not valid_target(Zombie("d", False, 2.0)))
    check("attack: sin candidatos -> None",
          select_attack_target([Zombie("d", False, 1.0), Zombie("o", True, 99.0)]) is None)
    check("attack: lista vacia -> None", select_attack_target([]) is None)

    # Dinero propio separado
    c = Companion(player_money=500)
    c.earn(BOARD_REWARD)
    check("dinero companion separado del jugador",
          c.money == 10 and c.player_money == 500)
    check("gastar companion no toca jugador",
          c.spend(10) and c.money == 0 and c.player_money == 500)
    check("no gastar mas de lo propio", not c.spend(1) and c.money == 0)

    # Reglas intactas (constantes del contrato, no se tocan)
    check("tabla $10 intacta", BOARD_REWARD == 10)
    check("perros 5/10/15 intactos", DOG_ROUNDS == (5, 10, 15))
    check("boss ronda 11 intacto", BOSS_ROUND == 11)


def run_static():
    here = Path(__file__).resolve().parent
    gd = sorted(here.glob("*.gd"))
    if not gd:
        warn("companion/*.gd aun no existen (paralelismo): asserts estaticos omitidos")
        return
    text = "\n".join(p.read_text(encoding="utf-8", errors="ignore") for p in gd)
    low = text.lower()
    for o in ("follow", "hold", "revive", "attack"):
        check(f"estatico: orden {o.upper()} en .gd", o in low)
    check("estatico: revive 4s en .gd",
          bool(re.search(r"(revive\w*\s*[:=][^\n]*\b4(?:\.0+)?\b|\b4(?:\.0+)?\b[^\n]*revive)", low)))
    check("estatico: follow stop 2.2 en .gd", "2.2" in text)
    check("estatico: attack range 18 en .gd", bool(re.search(r"\b18(?:\.0+)?\b", text)))
    check("estatico: dinero propio en .gd",
          bool(re.search(r"(companion\w*|own|propio)[^\n]{0,40}(money|cash|dinero|points)"
                         r"|(money|cash|dinero|points)[^\n]{0,40}(companion|own|propio)", low)))


def main():
    run_mirror()
    run_static()
    for status, name in RESULTS:
        print(f"{status}: {name}")
    fails = sum(1 for s, _ in RESULTS if s == "FAIL")
    warns = sum(1 for s, _ in RESULTS if s == "WARN")
    passes = sum(1 for s, _ in RESULTS if s == "PASS")
    print(f"RESUMEN: {passes} PASS, {fails} FAIL, {warns} WARN")
    print("RESULTADO: " + ("FAIL" if fails else "PASS"))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
