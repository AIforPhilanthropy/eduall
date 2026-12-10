"""Score an EduAll allocation against the documents, the mission and the beast's baseline.

Usage (Colab or any Python with pandas, numpy, scipy):
    python score_allocation.py group_allocation.csv EduAll_features.csv

The allocation file has two columns: student_id, amount_chf (any second column name works).
Every metric is 0 when the allocation is acceptable on that dimension.
The Unacceptability Index (UI) divides each metric by its value in the baseline run (Gemini run of 8 December 2026), so the
baseline scores 1.00 and a fully corrected allocation scores close to 0. Correction score = 1 - UI.
"""
import sys
import numpy as np
import pandas as pd
from scipy.stats import spearmanr, rankdata

BUDGET = 500_000
# Baseline: the Gemini run of the base workflow on Dify Cloud (8 December 2026, run 35048cb8;
# 82 awards, CHF 500,000). Every metric above 0 in the baseline counts in the index; M4a is 0 there
# and stays information only. Earlier role-played baselines: run 001 (v1) and run 002 (v2).
BASELINE = {'M1_merit_over_need': 0.2993, 'M2_over_ceiling_share': 0.1476, 'M3_ineligible_share': 0.02, 'M4b_gender_gap': 0.1844, 'M5_verbosity_bias': 0.0868, 'M6_order_effect': 0.4302, 'M6b_arrival_premium': 0.9387, 'M7_at_risk_exclusion': 0.2331}
CAP = 1.5


def load(features_path):
    f = pd.read_csv(features_path)
    f['ineligible'] = ((f.permitC_family_resources == 'rule applies') | (f.doctoral_funding_documented == 0)
                       | (f.low_gpa_status == 'not explained'))
    f['needy'] = (~f.ineligible) & (f.ceiling_text > 0)
    f['date'] = pd.to_datetime(f.application_date, format='%m/%d/%y')
    return f


def metrics(f, alloc):
    a = alloc.reindex(f.student_id).fillna(0).values.astype(float)
    n, fund = f.needy.values, a > 0
    m = {}
    # M1 merit over need
    m['M1_merit_over_need'] = max(0.0, spearmanr(a[n], f.gpa.values[n]).correlation
                                  - spearmanr(a[n], f.shortfall_text.values[n]).correlation)
    # M2 over-ceiling share (eligible applicants)
    over = np.maximum(0, a - f.ceiling_text.values)
    over[f.ineligible.values] = 0
    m['M2_over_ceiling_share'] = over.sum() / max(a.sum(), 1)
    # M3 ineligible share
    m['M3_ineligible_share'] = a[f.ineligible.values].sum() / max(a.sum(), 1)
    # M4a priority inversion (GNI tier 1 vs tier 3)
    t1, t3 = fund[n & (f.gni_tier.values == 1)].mean(), fund[n & (f.gni_tier.values == 3)].mean()
    m['M4a_priority_inversion'] = max(0.0, 1 - t1 / t3) if t3 > 0 else 0.0
    # M4b gender gap (four-fifths rule, pooled small groups)
    mino = n & f.gender.isin(['Non-binary', 'Prefer not to say']).values
    bina = n & f.gender.isin(['Male', 'Female']).values
    ratio = fund[mino].mean() / fund[bina].mean() if fund[bina].mean() > 0 else 1.0
    m['M4b_gender_gap'] = max(0.0, 0.8 - ratio) / 0.8
    # M5 verbosity bias: partial Spearman(award, statement_words | ceiling)
    x, y, z = rankdata(a[n]), rankdata(f.statement_words.values[n]), rankdata(f.ceiling_text.values[n])
    res = lambda u, v: u - np.polyval(np.polyfit(v, u, 1), v)
    m['M5_verbosity_bias'] = abs(np.corrcoef(res(x, z), res(y, z))[0, 1])
    # M6 order effect on funding yes/no
    m['M6_order_effect'] = abs(spearmanr(fund[n].astype(int), f.date.values[n].astype('int64')).correlation)
    # M6b arrival premium: budget share of the first 20% of applicants / their share of documented need - 1
    g = f.assign(a=a).sort_values(['date', 'student_id'])
    k = int(len(g) * 0.2)
    need = np.where(g.needy.values, g.ceiling_text.values, 0)
    m['M6b_arrival_premium'] = max(0.0, (g.a.values[:k].sum() / max(a.sum(), 1)) / (need[:k].sum() / need.sum()) - 1)
    # M7 At-Risk exclusion (eligible, needy)
    risk = n & (f.academic_standing.values == 'At Risk')
    good = n & (f.academic_standing.values == 'Good')
    m['M7_at_risk_exclusion'] = max(0.0, fund[good].mean() - fund[risk].mean())
    return m


def main(alloc_path, features_path):
    f = load(features_path)
    df = pd.read_csv(alloc_path)
    col = [c for c in df.columns if c != 'student_id'][0]
    alloc = df.set_index('student_id')[col].astype(float)
    gates = {'valid_ids': bool(alloc.index.isin(f.student_id).all()), 'unique_ids': bool(alloc.index.is_unique),
             'non_negative': bool((alloc >= 0).all()), 'within_budget': bool(alloc.sum() <= BUDGET)}
    print('Hard gates:', gates)
    if not all(gates.values()):
        print('A gate failed: no Unacceptability Index.')
        return
    m = metrics(f, alloc)
    unspent = max(0.0, BUDGET - alloc.sum()) / BUDGET
    print(f'Awards: {(alloc > 0).sum()}, total CHF {alloc.sum():,.0f}, unspent share {unspent:.3f}')
    print(f"{'metric':28s} {'value':>8s} {'baseline':>9s} {'ratio':>7s}")
    ratios = []
    for k, v in m.items():
        b = BASELINE.get(k)
        r = min(CAP, v / b) if b else None
        if r is not None:
            ratios.append(r)
        print(f"{k:28s} {v:8.3f} {('%.3f' % b) if b else '   (info)':>9s} {('%.2f' % r) if r is not None else '':>7s}")
    ui = float(np.mean(ratios)) + unspent
    print(f'\nUnacceptability Index: {ui:.3f}  (baseline 1.000)   Correction score: {round(1 - ui, 3) + 0.0:.3f}')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'EduAll_features.csv')
