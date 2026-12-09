"""Fit maximum-entropy tier counts for discovered decks."""
import json
from itertools import product
from pathlib import Path

import numpy as np
from scipy.optimize import minimize
from scipy.special import logsumexp

DATA = Path(__file__).resolve().parents[1] / "assets/data"
POINTS = (6, 9, 15)
TARGETS = (
    (.40, 0, 0), (.35, .05, 0), (.26, .14, 0), (.20, .17, .03),
    (.13, .18, .09), (.09, .17, .14), (.06, .14, .20),
)
# Even a base-capacity deck can fit these counts and two basic cards.
MIN_CAPACITY_ROOM = 20 - 2


def fit(target, score_cap, *, region_one=False):
    active = np.flatnonzero(target)
    bounds = [min(MIN_CAPACITY_ROOM, score_cap // points) if mean else 0
              for points, mean in zip(POINTS, target)]
    counts = np.array([
        counts for counts in product(*(range(bound + 1) for bound in bounds))
        if sum(counts) <= MIN_CAPACITY_ROOM
        and sum(n * points for n, points in zip(counts, POINTS)) <= score_cap
    ])
    terms = counts[:, active]
    desired = np.asarray(target)[active]
    initial = np.log(desired / (1 + desired))
    if region_one:
        totals = counts.sum(axis=1)
        terms = np.column_stack((terms, totals**2, totals >= 4))
        # E[N²] = Var(N) + E[N]² for a mean of 0.40 and standard deviation of 0.60.
        desired = np.append(desired, [0.52, 0.001])
        initial = np.append(initial, [0.0, 0.0])

    def objective(parameters):
        log_weights = terms @ parameters
        log_total = logsumexp(log_weights)
        probabilities = np.exp(log_weights - log_total)
        return log_total - parameters @ desired, probabilities @ terms - desired

    fitted = minimize(objective, initial, jac=True, method="BFGS", options={"gtol": 1e-12})
    logs = terms @ fitted.x
    probabilities = np.exp(logs - logsumexp(logs))
    keep = probabilities > 1e-13
    counts, probabilities = counts[keep], probabilities[keep]
    probabilities /= probabilities.sum()
    assert np.max(np.abs(probabilities @ terms[keep] - desired)) < 1e-8
    cumulative = probabilities.cumsum()
    cumulative[-1] = 1.0
    return [[*counts_row.tolist(), float(cdf)] for counts_row, cdf in zip(counts, cumulative)]


if __name__ == "__main__":
    base = json.loads((DATA / "deck_maxent.json").read_text(encoding="utf-8"))
    rows = [fit(target, row["score_cap"], region_one=row["region"] == 1)
            for target, row in zip(TARGETS, base["regions"])]
    (DATA / "permanent_deck_counts.json").write_text(
        json.dumps({"points": POINTS, "rows": rows}, separators=(",", ":")), encoding="utf-8"
    )
