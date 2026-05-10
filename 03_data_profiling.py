"""
Chimes Analytics Suite
File: 03_data_profiling.py
Purpose: Automated data profiling, anomaly detection, and executive summary
         (Uses synthetic in-memory data — no DB connection required for demo)
"""

import pandas as pd
import numpy as np
from datetime import date, timedelta
import random
import warnings
warnings.filterwarnings('ignore')

random.seed(42)
np.random.seed(42)

# ─── SYNTHETIC DATA GENERATION ───────────────────────────────────────────────

def generate_data(n_clients=120):
    programs = {
        1: ('Harborview Residential',    'residential'),
        2: ('Eastside Vocational Hub',   'vocational'),
        3: ('Behavioral Health Connect', 'behavioral'),
        4: ('Pathways Education Center', 'educational'),
        5: ('Community Living West',     'residential'),
    }
    funding = ['medicaid','medicaid','medicaid','state_grant','private']
    diagnoses = [
        'Intellectual Disability Mild','Autism Spectrum Disorder',
        'Intellectual Disability Moderate','Down Syndrome',
        'Behavioral Health Dual Diagnosis','Traumatic Brain Injury',
        None,  # ~8% missing — intentional data quality issue
    ]
    weights = [3, 3, 2, 1, 2, 1, 1]

    clients = []
    for i in range(1, n_clients + 1):
        prog_id = random.randint(1, 5)
        adm = date(2018, 1, 1) + timedelta(days=random.randint(0, 1800))
        clients.append({
            'client_id':        i,
            'program_id':       prog_id,
            'program_name':     programs[prog_id][0],
            'program_type':     programs[prog_id][1],
            'admission_date':   adm,
            'age_group':        random.choice(['youth','adult','adult','adult','senior']),
            'primary_diagnosis':random.choices(diagnoses, weights=weights)[0],
            'funding_source':   random.choice(funding),
            'status':           random.choices(['active','discharged'],weights=[85,15])[0],
        })

    clients_df = pd.DataFrame(clients)

    # Billing
    billing_rows = []
    for _, c in clients_df[clients_df['status']=='active'].iterrows():
        for m in range(12):
            month = date(2025, 1, 1) + timedelta(days=30 * m)
            billed = round(random.uniform(1800, 5200), 2)
            rate   = random.uniform(0.70, 1.02)  # occasional over-collection for anomaly
            billing_rows.append({
                'client_id':        c['client_id'],
                'service_month':    month,
                'billed_amount':    billed,
                'collected_amount': round(billed * rate, 2),
                'payer':            c['funding_source'],
                'claim_status':     random.choices(
                    ['paid','pending','denied','adjusted'],
                    weights=[70, 15, 8, 7])[0],
            })
    billing_df = pd.DataFrame(billing_rows)

    # Outcomes
    outcome_rows = []
    domains = ['independence','communication','employment','social']
    for _, c in clients_df[clients_df['status']=='active'].iterrows():
        for qtr in range(4):
            asmt_date = date(2025, 3, 1) + timedelta(days=90 * qtr)
            for d in domains:
                outcome_rows.append({
                    'client_id':      c['client_id'],
                    'assessment_date':asmt_date,
                    'domain':         d,
                    'score':          round(random.gauss(68, 14), 1),
                })
    outcomes_df = pd.DataFrame(outcome_rows)

    # Incidents
    incident_rows = []
    severities = ['low','medium','high','critical']
    sev_weights = [50, 30, 15, 5]
    for _, c in clients_df[clients_df['status']=='active'].sample(60).iterrows():
        n = random.randint(0, 5)
        for _ in range(n):
            sev = random.choices(severities, weights=sev_weights)[0]
            resolved = random.random() > 0.15
            incident_rows.append({
                'client_id':     c['client_id'],
                'program_name':  c['program_name'],
                'incident_date': date(2025, 1, 1) + timedelta(days=random.randint(0, 364)),
                'severity':      sev,
                'resolved':      resolved,
                'resolution_days': random.randint(1, 45) if resolved else None,
            })
    incidents_df = pd.DataFrame(incident_rows)

    return clients_df, billing_df, outcomes_df, incidents_df


# ─── PROFILING FUNCTIONS ──────────────────────────────────────────────────────

def profile_completeness(df, label):
    print(f"\n{'─'*55}")
    print(f"  DATA COMPLETENESS — {label}")
    print(f"{'─'*55}")
    total = len(df)
    for col in df.columns:
        nulls = df[col].isna().sum()
        pct   = nulls / total * 100
        flag  = " ⚠" if pct > 5 else ""
        print(f"  {col:<28} {nulls:>4} nulls  ({pct:5.1f}%){flag}")
    print(f"  Total rows: {total:,}")


def detect_anomalies(billing_df):
    print(f"\n{'─'*55}")
    print("  ANOMALY DETECTION — billing")
    print(f"{'─'*55}")
    over = billing_df[billing_df['collected_amount'] > billing_df['billed_amount']]
    print(f"  Collected > Billed (over-payment):  {len(over):>4} records")
    zero = billing_df[billing_df['billed_amount'] <= 0]
    print(f"  Zero or negative billed:            {zero.shape[0]:>4} records")
    denied = billing_df[billing_df['claim_status'] == 'denied']
    print(f"  Denied claims:                      {len(denied):>4} records")
    denial_rate = len(denied) / len(billing_df) * 100
    print(f"  Denial rate:                        {denial_rate:5.1f}%")
    leakage = (billing_df['billed_amount'] - billing_df['collected_amount'].clip(upper=billing_df['billed_amount'])).sum()
    print(f"  Estimated revenue leakage:          ${leakage:>10,.2f}")


def outcome_summary(outcomes_df):
    print(f"\n{'─'*55}")
    print("  OUTCOME SCORE SUMMARY BY DOMAIN")
    print(f"{'─'*55}")
    summary = outcomes_df.groupby('domain')['score'].agg(['mean','std','min','max','count'])
    summary.columns = ['Mean','Std','Min','Max','N']
    summary['Mean'] = summary['Mean'].round(1)
    summary['Std']  = summary['Std'].round(1)
    print(summary.to_string())


def incident_summary(incidents_df):
    print(f"\n{'─'*55}")
    print("  INCIDENT REPORT")
    print(f"{'─'*55}")
    by_sev = incidents_df['severity'].value_counts()
    for sev, cnt in by_sev.items():
        print(f"  {sev:<12} {cnt:>4} incidents")
    unresolved_critical = incidents_df[
        (incidents_df['severity'].isin(['high','critical'])) &
        (incidents_df['resolved'] == False)
    ]
    print(f"\n  Unresolved high/critical:           {len(unresolved_critical):>4} ⚠")
    avg_res = incidents_df.dropna(subset=['resolution_days'])['resolution_days'].mean()
    print(f"  Avg resolution time (days):         {avg_res:>5.1f}")


def executive_summary(clients_df, billing_df, outcomes_df, incidents_df):
    active = clients_df[clients_df['status']=='active']
    ytd_billed    = billing_df['billed_amount'].sum()
    ytd_collected = billing_df['collected_amount'].clip(upper=billing_df['billed_amount']).sum()
    coll_rate     = ytd_collected / ytd_billed * 100

    print("\n" + "="*55)
    print("  CHIMES ANALYTICS SUITE — EXECUTIVE SUMMARY")
    print("  Reporting Period: FY 2025")
    print("="*55)
    print(f"  Active clients:              {len(active):>6,}")
    print(f"  Programs tracked:            {clients_df['program_id'].nunique():>6}")
    print(f"  YTD billed revenue:          ${ytd_billed:>10,.0f}")
    print(f"  YTD collected revenue:       ${ytd_collected:>10,.0f}")
    print(f"  Collection rate:             {coll_rate:>9.1f}%")
    print(f"  Avg outcome score (all):     {outcomes_df['score'].mean():>9.1f}/100")
    print(f"  Total incidents (YTD):       {len(incidents_df):>6,}")
    print("="*55)


# ─── MAIN ─────────────────────────────────────────────────────────────────────

if __name__ == '__main__':
    clients_df, billing_df, outcomes_df, incidents_df = generate_data()

    executive_summary(clients_df, billing_df, outcomes_df, incidents_df)
    profile_completeness(clients_df, "clients")
    profile_completeness(billing_df, "billing")
    detect_anomalies(billing_df)
    outcome_summary(outcomes_df)
    incident_summary(incidents_df)

    print("\n✓ Data profiling complete. See 02_analytics_queries.sql for SQL equivalents.")
