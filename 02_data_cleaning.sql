--Audit Query (to log the exact INR saved from duplicate payouts)
WITH ranked_settlements AS (
    SELECT 
        utr_number,
        TRIM(ref_transaction_id) AS ref_transaction_id,
        settled_amount_inr,
        bank_mdr_fee,
        settlement_date,
        -- Assigns 1 to the first UTR for each transaction, and 2, 3... to duplicates
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(ref_transaction_id) 
            ORDER BY utr_number
        ) AS row_num
    FROM payment_recon.raw_bank_settlement
)
SELECT 
    COUNT(*) AS duplicate_rows_caught,
    SUM(settled_amount_inr) AS duplicate_payout_prevented_inr
FROM ranked_settlements
WHERE row_num > 1;



--Create the Clean Production Table
CREATE TABLE payment_recon.clean_bank_settlement AS
WITH ranked_settlements AS (
    SELECT 
        utr_number,
        TRIM(ref_transaction_id) AS ref_transaction_id,
        settled_amount_inr,
        bank_mdr_fee,
        settlement_date,
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(ref_transaction_id) 
            ORDER BY utr_number
        ) AS row_num
    FROM payment_recon.raw_bank_settlement
)
SELECT 
    utr_number,
    ref_transaction_id,
    settled_amount_inr,
    bank_mdr_fee,
    -- Parse mixed DD/MM/YYYY and YYYY-MM-DD text strings into real PostgreSQL DATEs
    CASE 
        WHEN settlement_date LIKE '%/%' THEN TO_DATE(settlement_date, 'DD/MM/YYYY')
        ELSE TO_DATE(settlement_date, 'YYYY-MM-DD')
    END AS settlement_date
FROM ranked_settlements
WHERE row_num = 1;

-- Optional: Enforce uniqueness now that duplicates are gone
ALTER TABLE payment_recon.clean_bank_settlement 
ADD PRIMARY KEY (ref_transaction_id);


CREATE TABLE payment_recon.clean_gateway_logs AS
SELECT
    -- 1. Clean transaction_id (remove spaces) and alias it as transaction_id
    TRIM(transaction_id) AS transaction_id,
    timestamp,
    merchant_id,
    merchant_tier,
    -- 2. Standardize bank_name to uppercase and alias it as bank_name
    UPPER(bank_name) AS bank_name,
    payment_mode,
    amount_inr,
    gateway_status
FROM payment_recon.raw_gateway_logs;

-- 3. Add a Primary Key constraint on transaction_id to prove 0 duplicates exist
ALTER TABLE payment_recon.clean_gateway_logs
ADD PRIMARY KEY (transaction_id);

CREATE TABLE payment_recon.clean_dispute_tickets AS
select
    TRIM(ticket_id) AS ticket_id,
    TRIM(transaction_id) AS transaction_id,
    issue_category,
    raised_timestamp,
    -- 1. Turn empty strings '' into NULL, then cast to TIMESTAMP using ::TIMESTAMP
    NULLIF(TRIM(resolved_timestamp), '')::TIMESTAMP AS resolved_timestamp,
    UPPER(TRIM(ticket_status)) AS ticket_status
FROM payment_recon.raw_dispute_tickets;

-- 2. Add a Primary Key constraint on ticket_id
ALTER TABLE payment_recon.clean_dispute_tickets
ADD PRIMARY KEY (ticket_id);

SELECT 'clean_gateway_logs' AS tbl, COUNT(*) FROM payment_recon.clean_gateway_logs
UNION ALL
SELECT 'clean_bank_settlement', COUNT(*) FROM payment_recon.clean_bank_settlement
UNION ALL
SELECT 'clean_dispute_tickets', COUNT(*) FROM payment_recon.clean_dispute_tickets;


