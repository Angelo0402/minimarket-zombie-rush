#!/usr/bin/env python3
"""Simulación headless determinista de personas (bots) para Minimarket.

Asiento Optimización 60fps / nota Lauren 7 (replay seed, §26).

Tres personas —casual, greedy, skilled— juegan las MISMAS rondas 1-15
con la misma seed. El azar del mundo (jitter de HP/daño por ronda y la
secuencia de la Mystery Box) se deriva de la seed por ronda/índice, no
del orden de decisiones: dos personas con la misma seed enfrentan la
misma amenaza y la misma suerte de caja. Misma seed => mismo resultado,
bit a bit (replay).

Modelo simple (a calibrar contra el harness real, ver README):
  - Zombies por ronda crecen en conteo y HP; perros en 5/10/15;
    boss en 11 (con adds reducidos).
  - Dinero propio: kills + tablas ($10/tabla, regla de Angelo).
  - Compras entre rondas según greed: puertas, arma de pared,
    Mystery Box, perks. Cada persona tiene su reserva y prioridades.
  - Daño recibido: presión concurrente (cap de zombies vivos) x
    exposición (riesgo) x tiempo de limpieza (HP total / DPS efectivo),
    con regeneración entre oleadas.

Salida: tabla de dificultad (supervivencia, dinero, muertes) + flags
de curva rota:
  - casual muere antes de la ronda X (X=8 por defecto): curva muy dura.
  - skilled termina sin reto (sobrevive 15 con HP mínimo alto): muy fácil.

Sin dependencias. No toca el juego: es un modelo de balance offline.
"""
from __future__ import annotations

import argparse
import json
import random
from dataclasses import dataclass, field

# --- Reglas de Angelo / constantes del modelo -------------------------------
BOARD_PAY = 10            # $10 por tabla reparada
START_MONEY = 500
DOG_ROUNDS = (5, 10, 15)  # perros 5/10/15
BOSS_ROUND = 11           # jefe ronda 11
CASUAL_EARLY_DEATH_ROUND = 8   # X: casual no debería morir antes de aquí
SKILLED_NO_CHALLENGE_MIN_HP = 60  # % HP mínimo: por encima, sin reto

DOOR_COST = 750
MAX_DOORS = 3
WALL_WEAPON_COST = 1000
MYSTERY_COST = 950
PERK_JUG_COST = 2500      # HP máx 100 -> 250
PERK_SPEED_COST = 3000    # +25% DPS (recarga)
AMMO_COST = 500

BASE_DPS = 130.0          # pistola inicial
WALL_DPS_MULT = 2.4
MYSTERY_DPS_MULT_RANGE = (1.9, 4.6)  # multiplicador sobre pistola
MAX_ALIVE = 12            # concurrencia: zombies vivos a la vez
REGEN_PER_SEC = 9.0       # regeneración entre oleadas
WAVE_GAP_FACTOR = 0.32    # fracción del tiempo bajo presión real


@dataclass(frozen=True)
class Persona:
    name: str
    aim: float        # 0-1: fracción de DPS que conecta (+ headshots)
    greed: float      # 0-1: propensión a gastar (mystery/puertas)
    risk: float       # 0-1: exposición (train pegado, sin kitear)
    kite: float       # 0-1: mitigación por movimiento
    reserve: int      # dinero que intenta no bajar (excepto emergencia)
    boards_per_round: int  # tablas que repara (ingreso + defensa)
    mystery_from_round: int  # primera ronda en que considera la caja

    # Umbral de greed para abrir puerta / tirar caja antes de tener
    # arma de pared y perk: greedy sí, casual/skilled esperan.


PERSONAS = (
    Persona("casual",  aim=0.45, greed=0.25, risk=0.30, kite=0.25,
            reserve=400, boards_per_round=10, mystery_from_round=9),
    Persona("greedy",  aim=0.60, greed=0.95, risk=0.65, kite=0.50,
            reserve=0,   boards_per_round=2,  mystery_from_round=2),
    Persona("skilled", aim=0.85, greed=0.55, risk=0.45, kite=0.80,
            reserve=250, boards_per_round=6,  mystery_from_round=6),
)


@dataclass
class RoundRow:
    round: int
    kind: str          # zombies | dogs | boss
    enemies: int
    kills: int
    hp_end: float
    money_end: int
    spent_round: int
    died: bool


@dataclass
class Result:
    persona: str
    seed: int
    rounds_survived: int   # rondas completadas
    death_round: int | None
    deaths: int
    money_end: int
    money_spent: int
    money_earned: int
    kills: int
    min_hp_pct: float
    purchases: list[str] = field(default_factory=list)
    rows: list[RoundRow] = field(default_factory=list)

    def summary(self) -> dict:
        return {
            "persona": self.persona,
            "seed": self.seed,
            "rounds_survived": self.rounds_survived,
            "death_round": self.death_round,
            "deaths": self.deaths,
            "money_end": self.money_end,
            "money_spent": self.money_spent,
            "money_earned": self.money_earned,
            "kills": self.kills,
            "min_hp_pct": round(self.min_hp_pct, 1),
            "purchases": self.purchases,
        }


def round_threat(rnd: int, seed: int) -> tuple[str, int, float, float]:
    """(tipo, enemigos, HP total, daño por golpe) — igual para toda persona.

    El jitter sale de Random(seed, ronda): misma seed, misma amenaza.
    """
    rng = random.Random(f"lauren7:{seed}:round:{rnd}")
    jitter_hp = rng.uniform(0.92, 1.08)
    jitter_dmg = rng.uniform(0.92, 1.08)

    if rnd in DOG_ROUNDS:
        count = 6 + 2 * (rnd // 5) + rnd // 2          # 5->10, 10->15, 15->19
        hp_each = 320 * (1.22 ** (rnd // 5 - 1)) * jitter_hp
        return "dogs", count, count * hp_each, 26 * jitter_dmg

    zombies = round(6 + 3.2 * (rnd - 1) + 0.18 * (rnd - 1) ** 2)
    hp_each = 150 * (1.14 ** (rnd - 1)) * jitter_hp
    if rnd == BOSS_ROUND:
        adds = round(zombies * 0.6)
        boss_hp = 7000 * jitter_hp
        return "boss", adds + 1, adds * hp_each + boss_hp, 30 * jitter_dmg
    dmg = 20 * (1.025 ** (rnd - 1)) * jitter_dmg
    return "zombies", zombies, zombies * hp_each, dmg


def mystery_quality(seed: int, box_index: int) -> float:
    """La n-ésima tirada de caja da lo mismo a quien la tire (misma seed)."""
    rng = random.Random(f"lauren7:{seed}:mystery:{box_index}")
    lo, hi = MYSTERY_DPS_MULT_RANGE
    return rng.uniform(lo, hi)


class Player:
    def __init__(self, persona: Persona, seed: int) -> None:
        self.p = persona
        self.seed = seed
        self.money = START_MONEY
        self.spent = 0
        self.earned = 0
        self.hp_max = 100.0
        self.hp = self.hp_max
        self.dps_mult = 1.0
        self.has_wall = False
        self.has_jug = False
        self.has_speed = False
        self.doors = 0
        self.box_index = 0
        self.purchases: list[str] = []

    def spend(self, cost: int, label: str, rnd: int) -> bool:
        if self.money < cost:
            return False
        self.money -= cost
        self.spent += cost
        self.purchases.append(f"r{rnd}:{label}(${cost})")
        return True

    def earn(self, amount: int) -> None:
        self.money += amount
        self.earned += amount

    @property
    def effective_dps(self) -> float:
        dps = BASE_DPS * self.dps_mult * self.p.aim
        if self.has_speed:
            dps *= 1.25
        return dps

    def shop(self, rnd: int) -> int:
        """Compras antes de la ronda `rnd`. Devuelve lo gastado en esta visita.

        Prioridades por greed:
          greedy: caja y puertas primero, perk cuando sobre.
          skilled: pared -> jug -> caja con reserva.
          casual: ahorra; pared tarde, caja muy tarde, perk si sobra.
        """
        before = self.spent
        p = self.p
        can = lambda cost: self.money - cost >= p.reserve or self.money >= cost and p.greed > 0.9

        # Greedy: caja primero (se queda con lo que salga, aunque sea
        # peor), puertas, jug si le alcanza, y otra tirada si el arma
        # quedó floja. Sin reserva: gasta todo lo que puede.
        if p.greed > 0.9:
            # Jug en cuanto le alcanza sin quedarse sin tirada: ni el
            # greedy sobrevive a HP 100 tirando caja para siempre.
            if (not self.has_jug and rnd >= 4
                    and self.money >= PERK_JUG_COST + MYSTERY_COST):
                if self.spend(PERK_JUG_COST, "jug", rnd):
                    self.has_jug = True
                    self.hp_max = 250.0
                    self.hp = self.hp_max
            if (rnd >= p.mystery_from_round and self.money >= MYSTERY_COST
                    and self.dps_mult < 3.0):
                self._roll_box(rnd)
            # Sin arma de caja todavía, guarda para la caja: no quema
            # el dinero en puertas antes de la primera tirada.
            while (self.doors < MAX_DOORS and self.money >= DOOR_COST
                   and (self.box_index > 0
                        or self.money >= DOOR_COST + MYSTERY_COST)):
                if self.spend(DOOR_COST, "door", rnd):
                    self.doors += 1
            if not self.has_jug and self.money >= PERK_JUG_COST:
                if self.spend(PERK_JUG_COST, "jug", rnd):
                    self.has_jug = True
                    self.hp_max = 250.0
                    self.hp = self.hp_max
            if (rnd >= p.mystery_from_round and self.dps_mult < 3.0
                    and self.money >= MYSTERY_COST):
                self._roll_box(rnd)
            # Rico y sin nada mejor que comprar: sigue tirando caja.
            while rnd >= p.mystery_from_round and self.money >= 4000:
                self._roll_box(rnd)

        # Arma de pared: skilled temprano, casual cuando junta, greedy si queda.
        if not self.has_wall and can(WALL_WEAPON_COST) and rnd >= 2:
            if self.spend(WALL_WEAPON_COST, "wall", rnd):
                self.has_wall = True
                self.dps_mult = max(self.dps_mult, WALL_DPS_MULT)

        # Puertas (no greedy): una cuando el mapa aprieta, con reserva.
        if p.greed <= 0.9 and self.doors < MAX_DOORS and rnd >= 4 + self.doors * 3:
            if can(DOOR_COST) and self.spend(DOOR_COST, "door", rnd):
                self.doors += 1

        # Jug: skilled en cuanto puede con reserva; casual solo si sobra mucho.
        jug_threshold = p.reserve if p.name != "casual" else 1200
        if not self.has_jug and self.money - PERK_JUG_COST >= jug_threshold and rnd >= 4:
            if self.spend(PERK_JUG_COST, "jug", rnd):
                self.has_jug = True
                self.hp_max = 250.0
                self.hp = self.hp_max

        # Speed cola: solo skilled/greedy con excedente.
        if (not self.has_speed and p.name != "casual" and rnd >= 8
                and self.money - PERK_SPEED_COST >= p.reserve):
            if self.spend(PERK_SPEED_COST, "speed", rnd):
                self.has_speed = True

        # Caja (no greedy): con reserva, desde su ronda; skilled re-tira
        # solo si su arma es floja, casual una vez.
        if p.greed <= 0.9 and rnd >= p.mystery_from_round:
            wants = self.dps_mult < 3.2 if p.name == "skilled" else self.box_index == 0
            if wants and self.money - MYSTERY_COST >= p.reserve:
                self._roll_box(rnd)

        # Munición: rondas altas sin arma de caja buena.
        if rnd >= 10 and self.dps_mult < 3.0 and self.money - AMMO_COST >= p.reserve:
            self.spend(AMMO_COST, "ammo", rnd)

        return self.spent - before

    def _roll_box(self, rnd: int) -> None:
        if not self.spend(MYSTERY_COST, "mystery", rnd):
            return
        quality = mystery_quality(self.seed, self.box_index)
        self.box_index += 1
        # Greedy se queda con lo que salga; los demás solo si mejora.
        if self.p.greed > 0.9 or quality > self.dps_mult:
            self.dps_mult = quality


def simulate(persona: Persona, seed: int = 42, rounds: int = 15) -> Result:
    player = Player(persona, seed)
    rows: list[RoundRow] = []
    kills = 0
    min_hp_pct = 100.0
    death_round: int | None = None

    for rnd in range(1, rounds + 1):
        spent_round = player.shop(rnd)
        kind, enemies, total_hp, dmg_per_hit = round_threat(rnd, seed)

        # Tiempo de limpieza y daño recibido bajo presión concurrente.
        clear_time = total_hp / player.effective_dps
        alive = min(enemies, MAX_ALIVE)
        exposure = 0.08 + 0.18 * persona.risk - 0.025 * player.doors
        # Zombies más rápidos cada ronda: la presión sube aunque el DPS
        # del jugador también (si no, la regeneración gana al final).
        speed_factor = 1.0 + 0.07 * (rnd - 1)
        incoming_dps = alive * (dmg_per_hit / 2.6) * max(exposure, 0.03) \
            * (1.0 - 0.55 * persona.kite) * speed_factor
        if kind == "dogs":
            incoming_dps *= 1.45   # rápidos, pegan seguido
        elif kind == "boss":
            incoming_dps *= 1.18
        net_dps = max(0.0, incoming_dps - REGEN_PER_SEC)
        damage = net_dps * clear_time * WAVE_GAP_FACTOR

        player.hp = player.hp_max  # regenera completo entre rondas
        hp_end = player.hp - damage
        died = hp_end <= 0
        min_hp_pct = min(min_hp_pct, max(hp_end, 0.0) / player.hp_max * 100)

        # Kills e ingreso: si muere, limpia solo una fracción de la ronda.
        frac = 1.0 if not died else max(0.15, player.hp / max(damage, 1.0))
        round_kills = round(enemies * frac)
        kills += round_kills
        reward = round(round_kills * (55 + 32 * persona.aim))
        boards = round(persona.boards_per_round * frac) * BOARD_PAY
        player.earn(reward + boards)

        rows.append(RoundRow(rnd, kind, enemies, round_kills,
                             round(max(hp_end, 0.0), 1), player.money,
                             spent_round, died))
        if died:
            death_round = rnd
            break

    survived = (death_round - 1) if death_round else rounds
    return Result(
        persona=persona.name, seed=seed, rounds_survived=survived,
        death_round=death_round, deaths=1 if death_round else 0,
        money_end=player.money, money_spent=player.spent,
        money_earned=player.earned, kills=kills, min_hp_pct=min_hp_pct,
        purchases=player.purchases, rows=rows,
    )


def curve_flags(results: list[Result], rounds: int = 15) -> list[str]:
    """Flags de curva rota. Lista vacía = curva sana según el modelo."""
    flags: list[str] = []
    by_name = {r.persona: r for r in results}
    casual, skilled = by_name.get("casual"), by_name.get("skilled")
    if casual and casual.death_round and casual.death_round < CASUAL_EARLY_DEATH_ROUND:
        flags.append(
            f"CURVA ROTA: casual muere en ronda {casual.death_round} "
            f"(< {CASUAL_EARLY_DEATH_ROUND}); demasiado dura al inicio.")
    if skilled and skilled.deaths == 0 and skilled.rounds_survived >= rounds \
            and skilled.min_hp_pct > SKILLED_NO_CHALLENGE_MIN_HP:
        flags.append(
            f"CURVA ROTA: skilled termina {rounds} rondas sin reto "
            f"(HP mínimo {skilled.min_hp_pct:.0f}% > {SKILLED_NO_CHALLENGE_MIN_HP}%); "
            "demasiado fácil al final.")
    return flags


def run_all(seed: int = 42, rounds: int = 15) -> list[Result]:
    return [simulate(p, seed=seed, rounds=rounds) for p in PERSONAS]


def format_table(results: list[Result], rounds: int = 15) -> str:
    lines = [
        f"seed={results[0].seed}  rondas=1-{rounds}  "
        f"(perros {DOG_ROUNDS}, boss {BOSS_ROUND}, tabla ${BOARD_PAY})",
        f"{'persona':<9} {'sobrevive':>9} {'muere':>6} {'muertes':>7} "
        f"{'dinero':>7} {'gastado':>8} {'kills':>6} {'HPmín%':>7}",
        "-" * 72,
    ]
    for r in results:
        lines.append(
            f"{r.persona:<9} {r.rounds_survived:>9} "
            f"{(str(r.death_round) if r.death_round else '-'):>6} "
            f"{r.deaths:>7} {r.money_end:>7} {r.money_spent:>8} "
            f"{r.kills:>6} {r.min_hp_pct:>7.1f}")
    flags = curve_flags(results, rounds)
    lines.append("")
    lines.extend(flags if flags else ["Curva: sin flags (casual aguanta el inicio, skilled tiene reto)."])
    return "\n".join(lines)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--seed", type=int, default=42, help="replay seed (default 42)")
    ap.add_argument("--rounds", type=int, default=15)
    ap.add_argument("--json", action="store_true", help="salida JSON")
    ap.add_argument("--detail", action="store_true", help="fila por ronda")
    args = ap.parse_args()

    results = run_all(seed=args.seed, rounds=args.rounds)
    if args.json:
        print(json.dumps({
            "seed": args.seed, "rounds": args.rounds,
            "results": [r.summary() for r in results],
            "flags": curve_flags(results, args.rounds),
        }, indent=2, ensure_ascii=False))
        return
    print(format_table(results, args.rounds))
    if args.detail:
        for r in results:
            print(f"\n[{r.persona}] compras: {', '.join(r.purchases) or 'ninguna'}")
            for row in r.rows:
                mark = " MUERE" if row.died else ""
                print(f"  r{row.round:<3} {row.kind:<8} enemigos={row.enemies:<3} "
                      f"kills={row.kills:<3} HP={row.hp_end:<6} "
                      f"$={row.money_end:<6} gasto=${row.spent_round}{mark}")


if __name__ == "__main__":
    main()
