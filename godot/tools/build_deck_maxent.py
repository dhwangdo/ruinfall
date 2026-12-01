"""Fit the finite integer maximum-entropy deck model; export exact score-DP samplers.

Run from repository root with Python, NumPy and SciPy. No optimizer runs in the game.
"""
import os
os.environ["OPENBLAS_NUM_THREADS"] = "1"
os.environ["OMP_NUM_THREADS"] = "1"
from pathlib import Path
from itertools import product
import argparse
import json
import math
import time
import re
import numpy as np
from scipy.optimize import minimize
from scipy.special import logsumexp

ROOT = Path(__file__).resolve().parents[2]
A = np.array([12., 8., 6., 15., 5.])
A_INT = [12, 8, 6, 15, 5]
MEAN_BASE = np.array([1.0, 1.125, .375, .5, .5])
MEAN_GROWTH = np.array([.5, .375, .125, .5, .25])
MINIMUM_BASIC_CARDS = 2
SIGMA_BASE, SIGMA_GROWTH = 6., 2.
CAP_SIGMA_BASE, CAP_SIGMA_GROWTH = 3.5, .35
EDITION_SOURCE = (ROOT / "godot/scripts/deck_editions.gd").read_text(encoding="utf-8")
EDITION_IDS = re.findall(r'"([^"]+)"', re.search(r"const IDS: Array\[String\] = \[(.*?)\]", EDITION_SOURCE, re.S)[1])
EDITION_SCORE_MAP = {
    key: int(value)
    for key, value in re.findall(r'"([^"\n]+)": (\d+)', re.search(r"const SCORES := \{(.*?)\}", EDITION_SOURCE, re.S)[1])
}
EDITION_SCORES = [EDITION_SCORE_MAP[key] for key in EDITION_IDS]
EDITION_TOTAL = sum(EDITION_SCORES)
PATTERNS = {}
for bits in product([0, 1], repeat=len(EDITION_IDS)):
    score = sum(b * s for b, s in zip(bits, EDITION_SCORES))
    bound = sum(bits[EDITION_IDS.index(key)] for key in ["legendCassiopeia", "legendLeo", "legendHorologium"] if key in EDITION_IDS)
    PATTERNS.setdefault(score, set()).add((bits[EDITION_IDS.index("gambit")], bits[EDITION_IDS.index("fantastic")], bound))


def fit(region):
    started = time.perf_counter()
    mean = MEAN_BASE + MEAN_GROWTH * (region - 1)
    sigma = SIGMA_BASE + SIGMA_GROWTH * (region - 1)
    cap_sigma = CAP_SIGMA_BASE + CAP_SIGMA_GROWTH * (region - 1)
    x_sigma = cap_sigma / 5.0
    score_mean = float(mean @ A)
    score_cap = int(math.ceil(score_mean + 7.0 * sigma))
    upper = [min(int(score_cap // A_INT[i]), EDITION_TOTAL if i == 3 else 100) for i in range(5)]

    # Enumerate all valid integer states within the score cap (tail probability < 1e-5).
    states = []
    for x in range(upper[0] + 1):
        rem0 = score_cap - 12 * x
        cap_base = 20 + 5 * x
        for z in range(min(upper[3], rem0 // 15) + 1):
            pats = PATTERNS.get(z)
            if not pats:
                continue
            rem1 = rem0 - 15 * z
            for y2 in range(min(upper[2], rem1 // 6) + 1):
                rem2 = rem1 - 6 * y2
                for y1 in range(min(upper[1], rem2 // 8) + 1):
                    rem3 = rem2 - 8 * y1
                    max_w = min(upper[4], rem3 // 5)
                    best_w = -1
                    for gambit, compression, bound in pats:
                        cap = cap_base - 20 * gambit
                        if compression:
                            cap = (cap * 4) // 5
                        if cap > 0 and y1 + y2 + bound + MINIMUM_BASIC_CARDS <= cap:
                            # Generated stickers need distinct special-or-higher hosts.
                            best_w = max(best_w, min(max_w, cap - y2 - MINIMUM_BASIC_CARDS))
                    if best_w >= 0:
                        for w in range(best_w + 1):
                            states.append((x, y1, y2, z, w))

    v = np.array(states, dtype=np.int16)
    s_centered = v @ A - score_mean
    x_centered = v[:, 0] - mean[0]
    # True 7-constraint MaxEnt: exact means E[v] = mean, exact Var(A.v) = sigma^2, exact Var(5*x) = cap_sigma^2.
    f = np.column_stack([
        v - mean,
        (s_centered * s_centered - sigma * sigma) / (sigma * sigma),
        (x_centered * x_centered - x_sigma * x_sigma) / (x_sigma * x_sigma),
    ])

    def objective(theta):
        logs = f @ theta
        normalizer = logsumexp(logs)
        p = np.exp(logs - normalizer)
        return normalizer, f.T @ p

    opt = minimize(
        objective,
        np.array([0., 0., 0., 0., 0., -0.5, -0.5]),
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
    eigenvalues, eigenvectors = np.linalg.eigh(actual_cov)

    h = opt.x[:5]
    gamma = float(-opt.x[5] / (sigma * sigma))
    beta_x = float(-opt.x[6] / (x_sigma * x_sigma))
    assert beta_x >= 0.0, f"Expected non-negative beta_x for region {region}, got {beta_x}"
    # Shift linear weights by c_shift * A so every shifted h_s[i] <= 0 (guarantees overflow-free DP in runtime).
    c_shift = float(np.max(h / A))
    h_s = h - c_shift * A

    # Measure exact validity acceptance rate of the unconstrained 1D score-DP proposal.
    dp = np.zeros(score_cap + 1, dtype=np.float64)
    dp[0] = 1.0
    for i in range(5):
        ndp = np.zeros(score_cap + 1, dtype=np.float64)
        ai = A_INT[i]
        for val in range(upper[i] + 1):
            log_wt = h_s[i] * val - (beta_x * (val - mean[0]) ** 2 if i == 0 else 0.0)
            wt = math.exp(log_wt)
            shift = ai * val
            if shift <= score_cap:
                ndp[shift:] += dp[:score_cap + 1 - shift] * wt
        dp = ndp
    s_grid = np.arange(score_cap + 1, dtype=np.float64)
    log_uncon = np.where(dp > 0.0, np.log(np.maximum(dp, 1e-300)) + c_shift * s_grid - gamma * (s_grid - score_mean) ** 2, -1e30)
    log_z_uncon = float(logsumexp(log_uncon))
    log_z_con = float(logsumexp(v @ h - gamma * (v @ A - score_mean) ** 2 - beta_x * (v[:, 0] - mean[0]) ** 2))
    acceptance = math.exp(log_z_con - log_z_uncon)

    boundary = [float(p[v[:, i] == upper[i]].sum()) for i in range(5)]
    record = dict(
        region=region,
        mean=mean.tolist(),
        score_mean=score_mean,
        score_sigma=sigma,
        cap_sigma=cap_sigma,
        score_cap=score_cap,
        upper=upper,
        linear=h.tolist(),
        gamma=gamma,
        beta_x=beta_x,
        c_shift=c_shift,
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
        eigenvalues=eigenvalues.tolist(),
        minimum_direction_cosine=abs(float(eigenvectors[:, 0] @ A / np.linalg.norm(A))),
        max_moment_error=float(abs(gradient).max()),
        upper_boundary_probability=boundary,
        acceptance=acceptance,
        entropy=float(value - opt.x @ gradient),
        seconds=time.perf_counter() - started,
        marginals=[np.bincount(v[:, i], weights=p, minlength=int(upper[i]) + 1).tolist() for i in range(5)],
    )
    print(json.dumps({k: report[k] for k in ["region", "states", "score_mean", "score_stddev", "capacity_mean", "capacity_stddev", "max_moment_error", "acceptance", "seconds"]}), flush=True)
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
                sampler="score-dp",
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
                generated_sticker_rarities=["special", "rare", "legendary"],
                regions=records,
            ),
            separators=(",", ":"),
        ),
        encoding="utf-8",
    )
    reportpath = ROOT / "docs/data/deck-maxent-validation.json"
    reportpath.parent.mkdir(parents=True, exist_ok=True)
    reportpath.write_text(json.dumps(reports, indent=2), encoding="utf-8")
