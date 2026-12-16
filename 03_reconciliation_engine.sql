CREATE OR REPLACE VIEW payment_recon.vw_reconciled_transactions AS
WITH calc_base AS (
    SELECT
        g.transaction_id,
        g.timestamp AS txn_timestamp,
        DATE(g.timestamp) AS txn_date,
        EXTRACT(HOUR FROM g.timestamp) AS txn_hour,
        g.merchant_id,
        g.merchant_tier,
        g.bank_name,
        g.payment_mode,
        g.amount_inr,
        g.gateway_status,
        -- 1. Expected net payout after MDR (0% UPI, 1.5% others)
        CASE 
            WHEN g.payment_mode = 'UPI' THEN g.amount_inr
            ELSE ROUND(g.amount_inr * 0.985, 2)
        END AS expected_net_inr,
        s.utr_number,
        -- 2. Replace NULL settled amount with 0 using COALESCE
        COALESCE(s.settled_amount_inr,0) AS bank_settled_inr,
        s.bank_mdr_fee,
        s.settlement_date,
        -- 3. Turnaround days (settlement_date - DATE(timestamp))
        (s.settlement_date - DATE(g.timestamp)) AS settlement_tat_days,
        d.ticket_id,
        d.issue_category,
        COALESCE(d.ticket_status, 'No Ticket') AS dispute_status
    FROM payment_recon.clean_gateway_logs g
    LEFT JOIN payment_recon.clean_bank_settlement s
        ON g.transaction_id = s.ref_transaction_id
    LEFT JOIN payment_recon.clean_dispute_tickets d
        ON g.transaction_id = d.transaction_id
)
SELECT
    *,
    -- 4. Variance: only calculate when bank_settled_inr > 0
    CASE 
        WHEN bank_settled_inr > 0 THEN ROUND(expected_net_inr - bank_settled_inr, 2)
        ELSE 0
    END AS variance_inr,
    -- 5. Five-bucket recon_status classification
    CASE
        WHEN gateway_status = 'FAILED' AND bank_settled_inr > 0 THEN 'Ghost Settlement (Refund Needed)'
        WHEN gateway_status = 'SUCCESS' AND bank_settled_inr = 0 THEN 'Missing Settlement (SLA Breach)'
        WHEN gateway_status = 'SUCCESS' AND (expected_net_inr - bank_settled_inr) > 1 THEN 'Amount Mismatch (Leakage)'
        WHEN gateway_status = 'SUCCESS' AND bank_settled_inr > 0 THEN 'Matched & Settled'
        ELSE 'Normal Failure / Pending'
    END AS recon_status
FROM calc_base;


SELECT 
    recon_status,
    COUNT(*) AS txn_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_share,
    SUM(amount_inr) AS total_gateway_inr,
    SUM(variance_inr) AS total_leakage_inr
FROM payment_recon.vw_reconciled_transactions
GROUP BY recon_status
ORDER BY txn_count DESC;

