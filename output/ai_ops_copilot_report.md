# AI-First Fintech Operations Copilot Report

Generated automatically from live PostgreSQL reconciliation telemetry (`payment_recon.vw_reconciled_transactions`) using **Gemini 2.5 Flash**.

---

### 1. AI-Surfaced Patterns & Anomalies

1. **UPI Rail Leakage Disproportionality & Concentration:** UPI accounts for the vast majority of `Amount Mismatch (Leakage)` volume across all institutions, with **SBI** (51 txns, ₹4,047.11 leakage) and **HDFC** (49 txns, ₹4,109.33 leakage) driving cumulative financial bleed. Despite UPI's zero-MDR regulatory framework in India, rounding errors, tax-splitting offsets, or multi-party aggregator fee deductions are improperly bleeding into merchant settlements.
2. **SBI Gateway Volatility & Morning Congestion:** State Bank of India (SBI) demonstrates critical temporal instability, representing 4 out of 5 severe hourly success-rate (SR) drops. Most notably on **2026-11-10 at Hour 09:00**, SBI suffered a staggering **43.33 percentage point SR crash** (from 93.33% down to 50.00%), trapping liquidity and spiking customer drop-offs during peak morning business hours.
3. **Dispute Inversion Across Settlement States:** Open disputes are heavily skewed toward `Missing Settlement (SLA Breach)` states (e.g., HDFC UPI shows 18 open disputes, SBI UPI shows 15) while `Amount Mismatch` and `Ghost Settlement` statuses register zero active merchant disputes. This indicates that merchants are manually flagging non-credit alerts (SLA non-receipt) rather than systematic over/under-settlements, leaving silent financial leakage un-disputed.

---

### 2. Testable Root-Cause Hypotheses (with Validation Plan)

#### a) SBI Hourly Success-Rate Drops & Elevated Failures
* **Hypothesis:** SBI’s core banking system (CBS) batch-processing or UPI switch rate-limiting (NPCI PSP volume caps) triggers simultaneous timeouts during peak morning transaction windows (e.g., 09:00 AM), resulting in unhandled socket drops that default to local transaction failures.
* **Validation Plan:** 
  * *Telemetry/Log Attributes:* Query the gateway request-response logs using `bank_name = 'SBI'`, `txn_hour = 9`, and isolate `gateway_error_code` alongside `http_status` and `round_trip_latency_ms`. Check for NPCI response code `91` (System Malfunction) or `96` (System Malfunction - Exceeded Timeout). Correlate with SBI infrastructure uptime logs for concurrent CPU/memory spikes on the UPI gateway adapter.

#### b) Positive Settlement Variances (`positive_leakage_inr`) on Zero-MDR UPI Rails
* **Hypothesis:** Payment aggregators or acquiring banks are passing downstream merchant settlement files containing dynamic currency conversion (DCC) markups, or marginal interchange/network fees are inadvertently being credited back or deducted via misconfigured gateway fee-matrix rules.
* **Validation Plan:** 
  * *Telemetry/Log Attributes:* Inspect raw settlement payout records (`settlement_file_amount` vs. `merchant_net_ledger_amount`) joining `bank_name`, `payment_mode = 'UPI'`, and `positive_leakage_inr > 0`. Extract metadata tags from the payout CSVs (e.g., `fee_type`, `tax_component`, `interchange_fee_inr`) to verify if a legacy fee-matrix rule is erroneously executing on zero-MDR transactions.

#### c) Open Dispute Concentration in SLA Breaches
* **Hypothesis:** Merchants lack real-time visibility into delayed acquirer payouts, forcing them to manually raise operational tickets only when a settlement crosses a hard 24–48 hour SLA threshold, whereas amount mismatches go unnoticed due to complex multi-tier ledger reconciliations.
* **Validation Plan:** 
  * *Telemetry/Log Attributes:* Cross-reference `open_disputes` count against merchant support ticket creation timestamps and `dispute_raised_by` (Merchant vs. Automated System). Query reconciliation audit logs to track the time delta (`settlement_timestamp` minus `transaction_timestamp`) for disputed vs. non-disputed transactions to establish the exact SLA breach threshold that triggers merchant panic.

---

### 3. Automated Stakeholder & Partner Bank Escalation Brief

#### A. External Nodal Bank Email
**To:** nodal.ops@sbi.co.in, merchant-support@sbi.co.in  
**Subject:** URGENT: Critical SLA Breaches & High Failure Rates — SBI Payment Gateway Reconciliation  

Dear SBI Nodal Operations Team,

Our automated reconciliation telemetry for the current monitoring cycle highlights critical operational and SLA performance degradations on the SBI acquiring gateway that require your immediate intervention:

* **SLA Breaches:** SBI UPI and Card channels have accumulated **145+ missing settlement instances** exceeding our mandatory settlement window, locking merchant liquidity.
* **Gateway Stability:** Severe hourly success-rate collapses (notably down to **50.00%** on Nov 10 at 09:00 hrs) are directly harming customer conversion and driving abnormal transaction failure volumes.

We request your technical team to review switch-level timeout configurations and clear the pending settlement files immediately. Please share an Incident Report and Estimated Time of Resolution (ETR) by 16:00 IST today.

Regards,  
Senior Fintech Business Operations & Analytics Lead  

---

#### B. Internal Ops Action Item (Daily Standup Priority Brief)
1. **Ghost Settlement Rapid Refunds:** Trigger automated payment reversals immediately for the 3 Ghost Settlement instances flagged (e.g., SBI Debit Card ₹72,344.20) to eliminate downstream fraud risk and customer chargeback exposure.
2. **Merchant SLA Proactive Communication:** Dispatch automated WhatsApp/Email notifications to merchants impacted by SBI and HDFC missing settlements *before* they log open disputes, offering a live tracking link to mitigate churn.
3. **Leakage Auto-Adjustment Runbook:** Deploy an automated ledger correction script for positive settlement variances and amount mismatches to automatically offset minor discrepancies (< ₹500) during the nightly EOD reconciliation run.

---

## 4. Reusable NL2SQL Stakeholder Query Prototype

**Stakeholder Prompt:** *Which Enterprise and Mid-Market merchants have open dispute tickets AND more than ₹50,000 in stuck settlements, ranked by total financial exposure?*

```sql
SELECT 
    merchant_id,
    merchant_tier,
    COUNT(DISTINCT ticket_id) AS open_disputes_count,
    ROUND(SUM(amount_inr), 2) AS total_financial_exposure
FROM payment_recon.vw_reconciled_transactions
WHERE merchant_tier IN ('Enterprise', 'Mid-Market')
  AND dispute_status = 'OPEN'
  AND utr_number IS NULL
GROUP BY merchant_id, merchant_tier
HAVING SUM(amount_inr) > 50000
ORDER BY total_financial_exposure DESC;
```

This query identifies Enterprise and Mid-Market merchants with open dispute tickets and unsettled transactions exceeding ₹50,000, ranking them from highest to lowest financial exposure.
