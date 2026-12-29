-- CCUA credit risk pipeline: data quality checks (SQLite)
--
-- STATUS: written against the table and column names in the capstone code.
-- NOT RUN ON REAL DATA: CCUA_Analytics.db was not available for this audit.
-- Syntax-tested on a small mock schema with sample rows, which showed Q7 and Q11
-- catch the issues they target.
-- Run with: sqlite3 CCUA_Analytics.db < quality/quality_checks.sql
--
-- Every check returns one row: check_id, check_name, failing_rows.
-- failing_rows = 0 means the check passes.

-- Q1. Uniqueness: Loan_ID is unique in Dim_Loan_Account
SELECT 'Q1' AS check_id, 'Loan_ID unique in Dim_Loan_Account' AS check_name,
       COUNT(*) - COUNT(DISTINCT Loan_ID) AS failing_rows
FROM Dim_Loan_Account;

-- Q2. Completeness: the Sprint 1 critical keys have no nulls
SELECT 'Q2', 'No nulls in Loan_ID, loan_amnt, purpose',
       COUNT(*)
FROM Dim_Loan_Account
WHERE Loan_ID IS NULL OR loan_amnt IS NULL OR purpose IS NULL;

-- Q3. Referential integrity: every scored loan exists in Dim_Loan_Account
SELECT 'Q3', 'Fact_Risk_Score.Loan_ID exists in Dim_Loan_Account',
       COUNT(*)
FROM Fact_Risk_Score r
LEFT JOIN Dim_Loan_Account l ON r.Loan_ID = l.Loan_ID
WHERE l.Loan_ID IS NULL;

-- Q4. Referential integrity: every branch_id exists in Dim_Branch
SELECT 'Q4', 'Dim_Loan_Account.branch_id exists in Dim_Branch',
       COUNT(*)
FROM Dim_Loan_Account l
LEFT JOIN Dim_Branch b ON l.branch_id = b.branch_id
WHERE l.branch_id IS NOT NULL AND b.branch_id IS NULL;

-- Q5. Validity: risk_score is a probability between 0 and 1
SELECT 'Q5', 'risk_score between 0 and 1',
       COUNT(*)
FROM Fact_Risk_Score
WHERE risk_score IS NULL OR risk_score < 0 OR risk_score > 1;

-- Q6. Consistency: risk_tier matches the certified bands (finding F3)
-- Low < 0.35, Medium 0.35 to < 0.60, High 0.60 to < 0.70, Critical >= 0.70
SELECT 'Q6', 'risk_tier matches certified bands',
       COUNT(*)
FROM Fact_Risk_Score
WHERE risk_tier <> CASE
        WHEN risk_score < 0.35 THEN 'Low'
        WHEN risk_score < 0.60 THEN 'Medium'
        WHEN risk_score < 0.70 THEN 'High'
        ELSE 'Critical'
      END;

-- Q7. Consistency: each decision matches its tier (finding F3)
-- Sprint 6 has three decision codes, so Medium and High both map to Manual Review
-- until the codes are expanded to the deck's four actions.
-- Expected to FAIL today for scores in [0.35, 0.40) and exactly 0.70,
-- because Sprint 6 uses 0.40 and > 0.70.
SELECT 'Q7', 'decision matches certified tier',
       COUNT(*)
FROM Fact_Underwriting_Decisions
WHERE decision <> CASE
        WHEN risk_score < 0.35 THEN 'Auto-Approve'
        WHEN risk_score < 0.70 THEN 'Manual Review'
        ELSE 'Auto-Reject'
      END;

-- Q8. Coverage: every scored loan has exactly one decision
SELECT 'Q8', 'one decision per scored loan',
       ABS((SELECT COUNT(*) FROM Fact_Risk_Score)
         - (SELECT COUNT(DISTINCT Loan_ID) FROM Fact_Underwriting_Decisions));

-- Q9. Reconciliation: decision summary adds up to the decision table
SELECT 'Q9', 'Fact_Decision_Summary totals match Fact_Underwriting_Decisions',
       ABS((SELECT SUM(loan_count) FROM Fact_Decision_Summary)
         - (SELECT COUNT(*) FROM Fact_Underwriting_Decisions));

-- Q10. Reconciliation: exposure by tier adds up to total exposure
SELECT 'Q10', 'Fact_Exposure_By_Tier total matches Fact_Portfolio_KPIs',
       CASE WHEN ABS((SELECT SUM(total_exposure) FROM Fact_Exposure_By_Tier)
                   - (SELECT total_exposure FROM Fact_Portfolio_KPIs)) < 1
            THEN 0 ELSE 1 END;

-- Q11. Definition check: share of unresolved loans counted as non-default
-- by the Sprint 1 encoding (finding F1). Not a pass/fail check: it sizes the problem.
SELECT 'Q11', 'unresolved loans encoded as 0 (Sprint 1 definition)',
       COUNT(*)
FROM Dim_Loan_Account
WHERE loan_status_encoded = 0
  AND loan_status NOT IN ('Fully Paid',
                          'Does not meet the credit policy. Status:Fully Paid');

-- Q12. Validity: no negative DTI
SELECT 'Q12', 'dti not negative',
       COUNT(*)
FROM Dim_Loan_Account
WHERE dti < 0;
