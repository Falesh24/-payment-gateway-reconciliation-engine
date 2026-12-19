Payment Gateway Settlement & Chargeback Reconciliation Engine

An end-to-end Fintech Business Operations & Data Analytics pipeline designed to automate three-way payment reconciliation across Gateway Logs, Partner Bank Settlement Files, and Customer Dispute Tickets using PostgreSQL, Microsoft Excel, Tableau Public, and a Python + Gemini AI Operations Copilot.
🔗 View Live Interactive Tableau Dashboard

1. Business Problem & Context

High-volume digital payment platforms process thousands of transactions daily across multiple partner banks (HDFC, ICICI, SBI, Axis, Kotak) and payment rails (UPI, Credit Card, Debit Card, Wallet). Manual spreadsheet reconciliation creates three critical operational risks:
• Duplicate Bank Payouts: Duplicate UTR entries in raw settlement files inflating merchant payouts.
• Silent Revenue Leakage & SLA Breaches: Gateway-successful transactions missing T+1/T+2 bank settlement or under-settled due to Merchant Discount Rate (MDR) and bank settlement discrepancies.
• Unprioritized Merchant Churn: High-value Enterprise and Small Merchants experiencing stuck payouts and open support disputes without automated triage or rapid root-cause escalation.

2. End-to-End Architecture (PostgreSQL → Excel → Tableau → GenAI Copilot)


Layer	Tool	Key Engineering & Analytical Deliverables
1. Data Warehouse & Heavy Recon
	PostgreSQL (DBeaver)	Schema design (payment_recon), deduplication via ROW_NUMBER(), mixed-date parsing (CASE WHEN + TO_DATE), 3-way LEFT JOIN master view (vw_reconciled_transactions), and window-function RCA queries (RANK(), LAG(), FILTER).
2. Ops Control Room & Modeling
	Microsoft Excel	Executive KPI summary, SUMIFS/COUNTIFS exception audit table, Dual Pivot SLA & Exposure Matrices with conditional formatting, a 3x Festive Surge Working Capital Simulator, and an interactive XLOOKUP + Nested IF Merchant Triage Card.
3. Executive Command View
	Tableau Public	Interactive 5-panel dashboard featuring dynamic bank filtering, SLA failure heatmaps, daily volume vs. success-rate dual-axis trends, and a Top 10 Open Dispute Merchant escalation queue.
4. AI-First Analytics Copilot
	Python + Gemini 3.5 Flash Lite	Automated exploratory pattern surfacing, testable root-cause hypothesis generation, Nodal Bank SLA escalation email drafting, and schema-grounded Natural-Language-to-SQL (NL2SQL).

2. End-to-End Architecture (PostgreSQL → Excel → Tableau → GenAI Copilot)Export to Sheets

3. Key Analytical Findings & Financial Impact (10,000 Transactions | ₹15.69 Cr)

• Reconciliation Health Breakdown:
	• Matched & Settled: 8,205 transactions (₹13.00 Cr | 82.05%)
	• Normal Failure / Pending: 1,079 transactions (₹1.64 Cr | 10.79%)
	• Missing Settlement (SLA Breach): 461 transactions (₹66,99,706.18 stuck in transit | 4.61%) — accounting for 98 of 110 open dispute tickets.
	• Amount Mismatch (Leakage): 247 transactions (₹19,960.36 net settlement variance across UPI ₹15,460.66, Debit Card ₹1,849.01, Credit Card ₹1,755.50, and Wallet ₹895.19).
	• Ghost Settlements (Refund Needed): 8 failed gateway transactions (₹3,02,255.48) settled by partner banks with 0 customer tickets raised yet—flagging immediate proactive refund opportunities.
• Duplicate Payout Prevention: SQL ROW_NUMBER() deduplication isolated and removed 163 duplicate UTR rows from raw bank settlement logs prior to payout calculation.
• Partner Bank Root-Cause Analysis (RCA):
	• SBI recorded the lowest gateway success rate at 83.84% (vs. 90.49%–92.04% across Axis, Kotak, ICICI, and HDFC) and a 16.06% normal failure rate, including a 43.33 percentage-point hourly server drop detected via LAG().
• Dispute Resolution Bottlenecks: Customer Debited, Merchant Not Credited generated 308 tickets (98 still OPEN), averaging 37.77 hours to resolve, while Ghost Settlement refund tickets averaged 48.50 hours.

4. AI-First Analytics Copilot (Python + Gemini 3.5 Flash Lite)

To eliminate manual triage bottlenecks and accelerate root-cause investigation, the pipeline integrates a modular AI Operations Copilot (scripts/05_ai_ops_copilot.py) connected directly to payment_recon.vw_reconciled_transactions:
• Automated Pattern Surfacing & Hypothesis Generation: Ingests live PostgreSQL reconciliation summaries and hourly LAG() drop anomalies to propose testable operational hypotheses (e.g., bank gateway timeouts vs. zero-MDR UPI under-settlements).
• Automated Stakeholder & Nodal Bank Escalation Briefs: Generates ready-to-send escalation emails for high-risk partner bank operations teams alongside P1 merchant retention action items.
• Schema-Grounded NL2SQL Prototype: Translates plain-English stakeholder questions into validated, read-only PostgreSQL queries grounded strictly in the vw_reconciled_transactions view schema.

📄 **[View Sample Generated Output](output/ai_ops_copilot_report.md)**


5. Repository Structure

Show Code
Download diagram SVG

6. Dashboard & Control Room Previews

### Tableau Public Executive Dashboard
![Tableau Dashboard](<assets/tableau_dashboard_preview.png>)

### Excel Operations Control Room
![Excel Control Room](<assets/excel_control_room.png>)
