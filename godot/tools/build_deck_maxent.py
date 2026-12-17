"""Fit the finite integer maximum-entropy deck model; export exact score-DP samplers.

Run from repository root with Python, NumPy and SciPy. No optimizer runs in the game.
"""
import os
os.environ["OPENBLAS_NUM_THREADS"] = "1"
os.environ["OMP_NUM_THREADS"] = "1"
from pathlib import Path
import argparse
import json
import math
import time
import re
import numpy as np
from scipy.optimize import minimize
from scipy.special import logsumexp

ROOT = Path(__file__).resolve().parents[2]
STICKER_SOURCE = (ROOT / "godot/scripts/stickers.gd").read_text(encoding="utf-8")
STICKERS_ENABLED = re.search(r"^const ENABLED := (true|false)$", STICKER_SOURCE, re.M)[1] == "true"
A_INT = [12, 8, 5, 15, 5 if STICKERS_ENABLED else 0]
A = np.array(A_INT, dtype=np.float64)
MEAN_BASE = np.array([1.0, .9375, .3125, .3, .5])
MEAN_GROWTH = np.array([.5, .375, .125, .3, .25])
if not STICKERS_ENABLED:
    MEAN_BASE[4] = MEAN_GROWTH[4] = 0.0
MINIMUM_BASIC_CARDS = 2
SIGMA_BASE, SIGMA_GROWTH = 6., 2.
CAP_SIGMA_BASE, CAP_SIGMA_GROWTH = 3.5, .35
TOTAL_RARE_SIGMA_BASE, TOTAL_RARE_SIGMA_GROWTH = .55, .05
EDITION_SOURCE = (ROOT / "godot/scripts/deck_editions.gd").read_text(encoding="utf-8")


def edition_ids(group):
    source = re.search(rf"const {group}: Array\[String\] = \[(.*?)\]", EDITION_SOURCE, re.S)[1]
    return re.findall(r'"([^"]+)"', source)


EDITION_IDS = edition_ids("BASE_IDS")
if STICKERS_ENABLED:
    EDITION_IDS.extend(edition_ids("STICKER_IDS"))
EDITION_SCORE_MAP = {
    key: int(value)
    for key, value in re.findall(r'"([^"\n]+)": (\d+)', re.search(r"const SCORES := \{(.*?)\}", EDITION_SOURCE, re.S)[1])
    if key in EDITION_IDS
}
UPGRADES = dict(re.findall(
    r'"([^"]+)": "([^"]+)"', re.search(r"const UPGRADES := \{(.*?)\}", EDITION_SOURCE, re.S)[1]
))
# Each family contributes zero or one edition. Only two families affect capacity.
reachable = {(0, False, False)}
for base in EDITION_IDS:
    if base in UPGRADES.values():
        continue
    reachable |= {
        (score + EDITION_SCORE_MAP[key], gambit or base == "gambit", compression or base == "fantastic")
        for score, gambit, compression in reachable
        for key in (base, UPGRADES.get(base)) if key is not None
    }
PATTERNS = {}
for score, gambit, compression in reachable:
    PATTERNS.setdefault(score, set()).add((gambit, compression))
EDITION_TOTAL = max(PATTERNS)


def fit(region):
    started = time.perf_counter()
    mean = MEAN_BASE + MEAN_GROWTH * (region - 1)
    sigma = SIGMA_BASE + SIGMA_GROWTH * (region - 1)
    cap_sigma = CAP_SIGMA_BASE + CAP_SIGMA_GROWTH * (region - 1)
    total_rare_sigma = TOTAL_RARE_SIGMA_BASE + TOTAL_RARE_SIGMA_GROWTH * (region - 1)
    constrained_variances = np.square([cap_sigma / 5.0, total_rare_sigma])
    score_mean = float(mean @ A)
    score_cap = int(math.ceil(score_mean + 7.0 * sigma))
    upper = [min(score_cap // points, EDITION_TOTAL if i == 3 else 100) if points else 0
             for i, points in enumerate(A_INT)]
    capacity_points, filled_points, empty_points, edition_points, sticker_points = A_INT

    # Enumerate all valid integer states within the score cap (tail probability < 1e-5).
    states = []
    for x in range(upper[0] + 1):
        rem0 = score_cap - capacity_points * x
        cap_base = 20 + 5 * x
        for z in range(min(upper[3], rem0 // edition_points) + 1):
            pats = PATTERNS.get(z)
            if not pats:
                continue
            rem1 = rem0 - edition_points * z
            for y2 in range(min(upper[2], rem1 // empty_points) + 1):
                rem2 = rem1 - empty_points * y2
                for y1 in range(min(upper[1], rem2 // filled_points) + 1):
                    rem3 = rem2 - filled_points * y1
                    max_w = min(upper[4], rem3 // sticker_points) if sticker_points else 0
                    best_w = -1
                    for gambit, compression in pats:
                        cap = cap_base - 20 * gambit
                        if compression:
                            cap = (cap * 4) // 5
                        if cap > 0 and y1 + y2 + MINIMUM_BASIC_CARDS <= cap:
                            # Generated stickers need distinct special-or-higher hosts.
                            best_w = max(best_w, min(max_w, cap - y2 - MINIMUM_BASIC_CARDS))
                    if best_w >= 0:
                        for w in range(best_w + 1):
                            states.append((x, y1, y2, z, w))

    v = np.array(states, dtype=np.int16)
    s_centered = v @ A - score_mean
    x_delta, filled_delta, empty_delta = (v[:, :3] - mean[:3]).T
    constrained_deltas = np.column_stack([x_delta, filled_delta + empty_delta])
    # Fit the means and the variances of score, capacity and total rare slots.
    f = np.column_stack([
        v - mean,
        (s_centered * s_centered - sigma * sigma) / (sigma * sigma),
        (constrained_deltas ** 2 - constrained_variances) / constrained_variances,
    ])

    def objective(theta):
        logs = f @ theta
        normalizer = logsumexp(logs)
        p = np.exp(logs - normalizer)
        return normalizer, f.T @ p

    opt = minimize(
        objective,
        np.array([0., 0., 0., 0., 0., -.5, -.5, -.5]),
        jac=True,
        method="L-BFGS-B",
        options={"maxiter": 1000, "gtol": 1e-10, "ftol": 1e-15, "maxcor": 25},
    )
    value, gradient = objective(opt.x)
    if np.max(abs(gradient)) > 2e-5:
        raise RuntimeError((region, opt.message, gradient))

    p = np.exp(f @ opt.x - value)
    actual_mean = p @ v
    centered = v - actual_mean
    actual_cov = (centered.T * p) @ centered
    # The disabled sticker coordinate is constant, so it has no principal direction.
    active = A > 0
    eigenvalues, eigenvectors = np.linalg.eigh(actual_cov[np.ix_(active, active)])

    h = opt.x[:5]
    gamma = float(-opt.x[5] / (sigma * sigma))
    cap_beta, total_rare_beta = -opt.x[6:] / constrained_variances

    filled, empty = np.indices((upper[1] + 1, upper[2] + 1))
    rare_scores = filled_points * filled + empty_points * empty
    allowed_rare = rare_scores <= score_cap
    rare_logs = (h[1] * filled + h[2] * empty
                 - total_rare_beta * (filled + empty - mean[1] - mean[2]) ** 2)
    capacity_steps = np.arange(upper[0] + 1)
    editions = np.arange(upper[3] + 1)
    stickers = np.arange(upper[4] + 1)
    groups = [
        (capacity_points * capacity_steps, h[0] * capacity_steps - cap_beta * (capacity_steps - mean[0]) ** 2),
        (edition_points * editions, h[3] * editions),
        (sticker_points * stickers, h[4] * stickers),
        (rare_scores[allowed_rare], rare_logs[allowed_rare]),
    ]

    # Measure exact validity acceptance rate of the unconstrained 1D score-DP proposal.
    dp = np.zeros(score_cap + 1, dtype=np.float64)
    dp[0] = 1.0
    log_shift = 0.0
    for group_scores, log_weights in groups:
        ndp = np.zeros(score_cap + 1, dtype=np.float64)
        max_log_weight = log_weights.max()
        log_shift += max_log_weight
        score_weights = np.bincount(group_scores, weights=np.exp(log_weights - max_log_weight))
        for shift in np.flatnonzero(score_weights):
            ndp[shift:] += dp[:score_cap + 1 - shift] * score_weights[shift]
        dp = ndp
    s_grid = np.arange(score_cap + 1, dtype=np.float64)
    log_uncon = np.where(dp > 0.0, np.log(np.maximum(dp, 1e-300)) - gamma * (s_grid - score_mean) ** 2, -1e30)
    log_z_uncon = float(logsumexp(log_uncon)) + log_shift
    log_z_con = value + float(mean @ h + opt.x[5:].sum())
    acceptance = math.exp(log_z_con - log_z_uncon)

    boundary = [float(p[v[:, i] == upper[i]].sum()) for i in range(5)]
    record = dict(
        region=region,
        mean=mean.tolist(),
        score_mean=score_mean,
        score_sigma=sigma,
        cap_sigma=cap_sigma,
        total_rare_sigma=total_rare_sigma,
        score_cap=score_cap,
        upper=upper,
        linear=h.tolist(),
        gamma=gamma,
        cap_beta=float(cap_beta),
        total_rare_beta=float(total_rare_beta),
    )
    report = dict(
        region=region,
        states=len(v),
        mean=actual_mean.tolist(),
        covariance=actual_cov.tolist(),
        score_mean=float(actual_mean @ A),
        score_stddev=math.sqrt(float(A @ actual_cov @ A)),
        capacity_mean=20.0 + 5.0 * float(actual_mean[0]),
        capacity_stddev=5.0 * math.sqrt(float(actual_cov[0, 0])),
        total_rare_mean=float(actual_mean[1:3].sum()),
        total_rare_stddev=math.sqrt(float(actual_cov[1:3, 1:3].sum())),
        eigenvalues=eigenvalues.tolist(),
        minimum_direction_cosine=abs(float(eigenvectors[:, 0] @ A[active] / np.linalg.norm(A[active]))),
        max_moment_error=float(abs(gradient).max()),
        upper_boundary_probability=boundary,
        acceptance=acceptance,
        entropy=float(value - opt.x @ gradient),
        seconds=time.perf_counter() - started,
        marginals=[np.bincount(v[:, i], weights=p, minlength=int(upper[i]) + 1).tolist() for i in range(5)],
    )
    print(json.dumps({k: report[k] for k in [
        "region", "states", "score_mean", "score_stddev", "capacity_mean", "capacity_stddev",
        "total_rare_mean", "total_rare_stddev", "max_moment_error", "acceptance", "seconds",
    ]}), flush=True)
    return record, report


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--regions", type=int, nargs="+", default=list(range(1, 11)))
    parser.add_argument("--output", default="godot/assets/data/deck_maxent.json")
    args = parser.parse_args()
    records = []
    reports = []
    for region in args.regions:
        record, report = fit(region)
        records.append(record)
        reports.append(report)
    path = ROOT / args.output
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        json.dumps(
            dict(
                model="maxent-v2",
                sampler="score-dp-rare-pair",
                weights=A.tolist(),
                edition_ids=EDITION_IDS,
                edition_scores=EDITION_SCORE_MAP,
                mean_base=MEAN_BASE.tolist(),
                mean_growth=MEAN_GROWTH.tolist(),
                sigma_base=SIGMA_BASE,
                sigma_growth=SIGMA_GROWTH,
                cap_sigma_base=CAP_SIGMA_BASE,
                cap_sigma_growth=CAP_SIGMA_GROWTH,
                minimum_basic_cards=MINIMUM_BASIC_CARDS,
                generated_sticker_rarities=["special", "rare", "legendary"] if STICKERS_ENABLED else [],
                regions=records,
            ),
            separators=(",", ":"),
        ),
        encoding="utf-8",
    )
    reportpath = ROOT / "docs/data/deck-maxent-validation.json"
    reportpath.parent.mkdir(parents=True, exist_ok=True)
    reportpath.write_text(json.dumps(reports, indent=2), encoding="utf-8")
