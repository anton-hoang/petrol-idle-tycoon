#!/usr/bin/env python3
"""
Deterministic Stage 1 Economy Pacing Simulator for Gas Empire: Idle Tycoon.
Reads exact values from res://data/ JSON files and simulates an active player
to verify the 3 target pacing milestones:
  1. First upgrade (~10s)
  2. Manager unlock (~5-10 min)
  3. Prestige unlock ($1,000,000 run revenue, ~45-90 min)
"""
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def load_json(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def simulate() -> None:
    econ = load_json("data/economy.json")
    stage = load_json("data/stages/stage_1.json")
    upgs = {u["id"]: u for u in load_json("data/upgrades/upgrades.json")["upgrades"]}
    vehs = {v["id"]: v for v in load_json("data/vehicles/vehicles.json")["vehicles"]}

    levels = {uid: int(upgs[uid].get("initial_level", 0)) for uid in stage["upgrade_ids"]}
    money = float(econ["starting_money"])
    run_rev = 0.0

    first_upg_t = None
    manager_t = None
    prestige_t = None

    def cost_of(uid: str) -> float:
        d = upgs[uid]
        cur = levels[uid]
        init = int(d.get("initial_level", 0))
        max_l = int(d.get("max_level", 100))
        if uid == "pump_count":
            max_l = min(max_l, int(stage["max_pumps"]))
        if cur >= max_l:
            return float("inf")
        return float(d["base_cost"]) * (float(d["growth_rate"]) ** max(0, cur - init))

    def income_per_sec() -> float:
        base_p = float(stage["base_fuel_price"])
        cashier_mult = 1.0 + levels["cashier"] * float(upgs["cashier"]["effect_per_level"])
        mgr_mult = 1.0 + levels["manager"] * float(upgs["manager"]["effect_per_level"])
        g_mult = cashier_mult * mgr_mult
        store_per_car = levels["convenience_store"] * float(upgs["convenience_store"]["effect_per_level"]) * g_mult

        spd_lvl = levels["pump_speed"]
        att_lvl = levels["attendants"]
        has_att = att_lvl > 0
        spd_mult = 1.0 + spd_lvl * float(upgs["pump_speed"]["effect_per_level"])
        if has_att:
            spd_mult *= 1.0 + att_lvl * float(upgs["attendants"]["effect_per_level"])
        else:
            # Active player tapping early + self service (~0.85x effective)
            spd_mult *= 0.85

        total_w = 0.0
        w_inc = 0.0
        w_pt = 0.0
        w_liters = 0.0
        for vid in stage["vehicle_ids"]:
            v = vehs[vid]
            w = float(v["spawn_weight"])
            liters = float(v["liters"])
            inc = liters * base_p * (float(v["price_multiplier"]) + float(v.get("tip_bonus", 0.0))) * g_mult + store_per_car
            pt = max(0.25, float(v["base_pump_time"]) / spd_mult)
            total_w += w
            w_inc += w * inc
            w_pt += w * pt
            w_liters += w * liters

        avg_inc = w_inc / total_w
        avg_pt = w_pt / total_w
        avg_liters = w_liters / total_w
        # Subtract wholesale restock cost ratio
        net_per_car = avg_inc - avg_liters * base_p * float(econ["fuel_wholesale_cost_ratio"])

        sign_rate = 1.0 + levels["signage_lights"] * float(upgs["signage_lights"]["effect_per_level"])
        spawn_int = max(float(stage["min_spawn_interval_sec"]), float(stage["base_spawn_interval_sec"]) / sign_rate)
        arrivals = 1.0 / spawn_int
        cap = float(levels["pump_count"]) / (avg_pt + 0.8)
        eff_cars = min(arrivals, cap)
        return max(0.1, eff_cars * net_per_car)

    # Simulate up to 120 minutes at 1-second steps
    for sec in range(1, 120 * 60 + 1):
        ips = income_per_sec()
        # Small average bonus from active play (VIP taps + occasional minigame ~+10%)
        earned = ips * 1.10
        money += earned
        run_rev += earned

        # Greedy ROI buyer with preference for unlocking key milestones
        bought = True
        while bought:
            bought = False
            best_uid = None
            best_score = -1.0
            base_ips = income_per_sec()
            for uid in stage["upgrade_ids"]:
                if uid in ("tank_capacity", "fuel_supply", "canopy"):
                    # Keep infrastructure reasonably leveled up as money grows
                    c = cost_of(uid)
                    if c <= money * 0.25 and levels[uid] < 12:
                        score = 0.05 / max(1.0, c)
                        if score > best_score:
                            best_score = score
                            best_uid = uid
                    continue
                c = cost_of(uid)
                if c > money:
                    continue
                levels[uid] += 1
                gain = max(0.01, income_per_sec() - base_ips)
                levels[uid] -= 1
                priority = 2.0 if (uid == "manager" and levels["manager"] == 0) else 1.0
                score = (gain * priority) / max(1.0, c)
                if score > best_score:
                    best_score = score
                    best_uid = uid
            if best_uid is not None:
                c = cost_of(best_uid)
                money -= c
                levels[best_uid] += 1
                bought = True
                if first_upg_t is None:
                    first_upg_t = sec
                if best_uid == "manager" and manager_t is None:
                    manager_t = sec

        if prestige_t is None and run_rev >= float(stage["prestige_threshold"]):
            prestige_t = sec
            break

    print("=== Stage 1 Pacing Simulation Results ===")
    print(f"  First upgrade : {first_upg_t}s (target: ~10s)")
    print(f"  Manager unlock: {manager_t/60:.2f} min ({manager_t}s) (target: 5-10 min)" if manager_t else "  Manager unlock: NOT REACHED")
    print(f"  Prestige ($1M): {prestige_t/60:.2f} min ({prestige_t}s) (target: 45-90 min)" if prestige_t else f"  Prestige ($1M): NOT REACHED (rev={run_rev:,.0f})")
    print(f"  End income/sec: ${income_per_sec():,.1f}/s")
    print("  End levels    :", levels)


if __name__ == "__main__":
    simulate()
