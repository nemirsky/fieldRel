#!/usr/bin/env python3
"""
De-identify a real one-row-per-interval warranty table into the package's `heater_*` sample data.

Input (not distributed): the upstream intervals export, one row per heater interval with columns
vin, state, delivery_station_city, koppen_zone, in_service_date, event_number, interval_start, interval_end,
runtime_days, failed, censor, service_request_number, interval_type.

What is done, in order:
  1. a random half of the vehicles is kept (so fleet volumes are not the real ones);
  2. every kept vehicle gets a new id VIN00001 ... in random order;
  3. all of a vehicle's dates (in-service, claim created, claim completed) are shifted earlier by the same random
     0-14 days, so no real date survives while the intervals stay consistent (the as-of date is unchanged);
  4. ticket numbers, delivery-station cities and the interval description are dropped; state and climate zone stay;
  5. a supplier S1 / S2 / S3 is assigned to every vehicle at random (45 / 30 / 25 %), with no relation to the data;
  6. the raw pair is reconstructed: the roster (vin, in_service, home_state, climate, supplier) and the claims
     (vin, claim_id, created = claim date, completed = install date of the replacement), so build_intervals()
     rebuilds the intervals the way it would from a warranty system; the shifted upstream intervals are kept as a
     reference for the agreement check in make_datasets.R.

    python3 deidentify_heater.py <input.csv> <output_dir> --asof 2026-12-06 --keep 0.5 --seed 2026
"""
import argparse, csv, random, collections, datetime as dt

ap = argparse.ArgumentParser(); ap.add_argument("input"); ap.add_argument("out_dir")
ap.add_argument("--asof", required=True); ap.add_argument("--keep", type=float, default=0.5); ap.add_argument("--seed", type=int, default=2026)
a = ap.parse_args()
D = lambda s: dt.date.fromisoformat(s); asof = D(a.asof)
rows = list(csv.DictReader(open(a.input, encoding="utf-8-sig")))
byv = collections.defaultdict(list)
for r in rows: byv[r["vin"]].append(r)
rng = random.Random(a.seed)
vins = sorted(byv); rng.shuffle(vins)
kept = vins[: int(round(len(vins) * a.keep))]
rng.shuffle(kept)
new_id = {v: "VIN%05d" % (i + 1) for i, v in enumerate(kept)}
shift = {v: dt.timedelta(days=-rng.randint(0, 14)) for v in kept}
supplier = {v: rng.choices(["S1", "S2", "S3"], weights=[45, 30, 25])[0] for v in kept}

fleet, claims, ref = [], [], []
for v in kept:
    rs = sorted(byv[v], key=lambda r: int(r["event_number"])); d = shift[v]
    fleet.append(dict(vin=new_id[v], in_service=(D(rs[0]["in_service_date"]) + d).isoformat(), home_state=rs[0]["state"],
                      climate=rs[0]["koppen_zone"], supplier=supplier[v]))
    for k, r in enumerate(rs):
        start = D(r["interval_start"]) + d
        end = asof if r["censor"] == "1" else D(r["interval_end"]) + d
        ref.append(dict(vin=new_id[v], event_number=r["event_number"], in_service=(D(r["in_service_date"]) + d).isoformat(),
                        interval_start=start.isoformat(), interval_end=end.isoformat(), runtime_days=(end - start).days,
                        failed=r["failed"], censor=r["censor"], home_state=r["state"], climate=r["koppen_zone"], supplier=supplier[v]))
        if r["failed"] == "1":
            nxt = rs[k + 1] if k + 1 < len(rs) else None            # the replacement's start is the claim's completed date
            claims.append(dict(vin=new_id[v], created=(D(r["interval_end"]) + d).isoformat(),
                               completed=(D(nxt["interval_start"]) + d).isoformat() if nxt else ""))
claims.sort(key=lambda c: (c["created"], c["vin"]))
for i, c in enumerate(claims):
    c["claim_id"] = "C%06d" % (i + 1); c["status"] = "Closed"; c["part_number"] = "HTR-5000-A"; c["labor_code"] = "L-HTR-REPLACE"
fleet.sort(key=lambda f: f["vin"])
def write(name, recs, cols):
    with open(f"{a.out_dir}/{name}", "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=cols); w.writeheader(); w.writerows(recs)
write("heater_fleet.csv", fleet, ["vin", "in_service", "home_state", "climate", "supplier"])
write("heater_claims.csv", claims, ["vin", "claim_id", "created", "completed", "status", "part_number", "labor_code"])
write("heater_intervals_reference.csv", ref, ["vin", "event_number", "in_service", "interval_start", "interval_end", "runtime_days", "failed", "censor", "home_state", "climate", "supplier"])
print(f"kept {len(kept)} of {len(vins)} vehicles; {len(claims)} claims; {len(ref)} reference intervals; as of {asof}")
