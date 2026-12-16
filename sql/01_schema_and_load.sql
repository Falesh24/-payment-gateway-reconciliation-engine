CREATE SCHEMA IF NOT EXISTS payment_recon;

CREATE TABLE payment_recon.raw_gateway_logs (
    transaction_id VARCHAR(50),
    timestamp TIMESTAMP,
    merchant_id VARCHAR(50),
    merchant_tier VARCHAR(50),
    bank_name VARCHAR(50),
    payment_mode VARCHAR(50),
    amount_inr NUMERIC(12,2),
    gateway_status VARCHAR(50)
);


CREATE TABLE payment_recon.raw_bank_settlement ( 
    utr_number VARCHAR(50),
    ref_transaction_id VARCHAR(50),
    settled_amount_inr NUMERIC(12,2),
    bank_mdr_fee NUMERIC(12,2),
    settlement_date VARCHAR(50)
);

CREATE TABLE payment_recon.raw_dispute_tickets ( 
    ticket_id VARCHAR(50),
    transaction_id VARCHAR(50),
    issue_category VARCHAR(100),
    raised_timestamp TIMESTAMP,
    resolved_timestamp VARCHAR(50),
    ticket_status VARCHAR(50)
);
