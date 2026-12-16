WITH bank_metrics AS (
    SELECT
        bank_name,
        COUNT(*) AS total_txns,
        -- 1. Gateway Success Rate % using FILTER
        ROUND(
            COUNT(*) FILTER (WHERE gateway_status = 'SUCCESS') * 100.0 / COUNT(*),
            2
        ) AS success_rate_pct,
        -- 2. Average Settlement Turnaround Time in days
        ROUND(AVG(settlement_tat_days), 2) AS avg_tat_days,
        -- 3. Count of Missing Settlements (SLA Breaches)
        COUNT(*) FILTER (WHERE recon_status = 'Missing Settlement (SLA Breach)') AS sla_breach_count,
        -- 4. Total INR stuck in Missing Settlements
        COALESCE(
            SUM(amount_inr) FILTER (WHERE recon_status = 'Missing Settlement (SLA Breach)'),
            0
        ) AS stuck_settlement_inr,
        -- 5. Total MDR Variance Leakage (only positive leakages where variance_inr > 0)
        COALESCE(
            SUM(variance_inr) FILTER (WHERE variance_inr > 0),
            0
        ) AS mdr_leakage_inr
    FROM payment_recon.vw_reconciled_transactions
    GROUP BY bank_name
)
SELECT
    -- 6. Rank banks from lowest success rate (worst) to highest (best)
    RANK() OVER (ORDER BY success_rate_pct ASC) AS risk_rank,
    bank_name,
    total_txns,
    success_rate_pct,
    avg_tat_days,
    sla_breach_count,
    stuck_settlement_inr,
    mdr_leakage_inr
FROM bank_metrics
ORDER BY risk_rank;

WITH hourly_bank_stats AS (
    SELECT
        bank_name,
        txn_date,
        txn_hour,
        COUNT(*) AS hourly_txns,
        ROUND(
            COUNT(*) FILTER (WHERE gateway_status = 'SUCCESS') * 100.0 / COUNT(*),
            2
        ) AS hourly_sr
    FROM payment_recon.vw_reconciled_transactions
    GROUP BY bank_name, txn_date, txn_hour
    HAVING COUNT(*) >= 10
),
sr_trends AS (
    SELECT
        bank_name,
        txn_date,
        txn_hour,
        hourly_txns,
        hourly_sr,
        -- 1. Grab the previous hour's success rate for the SAME bank in chronological order
        LAG(hourly_sr) OVER (
            PARTITION BY bank_name 
            ORDER BY txn_date, txn_hour
        ) AS prev_hour_sr
    FROM hourly_bank_stats
)
SELECT
    bank_name,
    txn_date,
    txn_hour,
    hourly_txns,
    prev_hour_sr,
    hourly_sr,
    -- 2. Calculate how many percentage points the success rate dropped
    ROUND(prev_hour_sr - hourly_sr, 2) AS sr_drop_pct_pts
FROM sr_trends
WHERE (prev_hour_sr - hourly_sr) > 15
ORDER BY sr_drop_pct_pts DESC
LIMIT 15;

SELECT
    merchant_id,
    merchant_tier,
    COUNT(*) AS total_txns,
    COUNT(*) FILTER (WHERE recon_status = 'Missing Settlement (SLA Breach)') AS stuck_txns,
    COALESCE(
        SUM(amount_inr) FILTER (WHERE recon_status = 'Missing Settlement (SLA Breach)'),
        0
    ) AS stuck_inr,
    COUNT(*) FILTER (WHERE dispute_status = 'OPEN') AS open_disputes
FROM payment_recon.vw_reconciled_transactions
GROUP BY merchant_id, merchant_tier
-- 1. Filter ONLY merchants with at least 1 open dispute OR stuck INR > 25,000
HAVING COUNT(*) FILTER (WHERE dispute_status = 'OPEN') >= 1
    OR COALESCE(SUM(amount_inr) FILTER (WHERE recon_status = 'Missing Settlement (SLA Breach)'), 0) > 25000
ORDER BY stuck_inr DESC, open_disputes DESC
LIMIT 15;

SELECT
    issue_category,
    ticket_status,
    COUNT(*) AS ticket_count,
    -- Calculate average resolution time in hours (only for CLOSED tickets where resolved_timestamp is not NULL)
    ROUND(
        AVG(
            EXTRACT(EPOCH FROM (resolved_timestamp - raised_timestamp)) / 3600.0
        ),
        2
    ) AS avg_resolution_hours
FROM payment_recon.clean_dispute_tickets
GROUP BY issue_category, ticket_status
ORDER BY issue_category, ticket_status;

SELECT * FROM payment_recon.vw_reconciled_transactions;



