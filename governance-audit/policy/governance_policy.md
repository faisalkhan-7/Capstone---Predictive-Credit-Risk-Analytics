# CCUA credit risk pipeline: data governance policy

**Scope:** the CCUA predictive credit risk pipeline (raw loan data, CCUA_Analytics.db, the risk model and the Power BI suite).
**Status:** proposed, based on the governance audit in this repo.

## 1. Definitions

- One certified definition per metric lives in the business glossary (`glossary/business_glossary.dhub.yaml`). Code, tables and dashboards use it.
- **Default** counts resolved loans only. Current, Late and grace-period loans are excluded.
- Model outputs are always labelled **predicted**. A model score is never reported as a default rate.
- Risk-tier cutoffs (0.35, 0.60, 0.70) are stored in one config table and read by every pipeline, never hard-coded.
- Changing a certified definition or cutoff needs sign-off from the data owner and the risk lead, and a dated entry in the change log.

## 2. Classification and access

| Level | Examples | Who can see row-level data |
| --- | --- | --- |
| Internal | loan_amnt, grade, dti, loan_status | All analysts |
| Confidential | annual_inc, emp_length, home_ownership | Risk analysts and underwriters |
| Confidential decision | risk_score, risk_tier, decision | Underwriters for their own cases, risk leads |
| Proxy risk | addr_state, zip_code, region, province | Risk leads, aggregate views only for everyone else |

- Access is granted by role, not by person, and reviewed every quarter.
- The Power BI "demographic detail" export is limited to risk leads, and every export is logged.

## 3. Proxy fields and fair lending

- Proxy-risk fields are not used as model inputs unless a documented fairness review approves them.
- Before each model release, default rates and approval rates are compared across region and province. Any gap above an agreed tolerance is reviewed before release.
- Fields used in segmentation (home_ownership, emp_length) have a written business reason in the data dictionary.

## 4. Lineage and documentation

- Every table in CCUA_Analytics.db has an owner, a description and documented upstream sources (`lineage/lineage.dhub.yaml`).
- Every source is documented, including how loans are assigned to branches in Dim_Branch.
- Text-to-number conversions (such as emp_length) are written down in the data dictionary.

## 5. Data quality

- The checks in `quality/quality_checks.sql` run after every pipeline load.
- A failure in Q1 to Q8 (keys, integrity, validity, decision logic) blocks the dashboard refresh. A failure in Q9 to Q12 raises a warning.
- Missing values are excluded from analysis and never filled with 0 without a documented reason.

## 6. Auditability and model monitoring

- Underwriting decisions are append-only. Each row stores the run timestamp, model version and threshold version.
- Decision history is kept for an agreed retention period so any past decision can be explained.
- Model performance (default rate by tier, score drift, approval rates by region) is reviewed monthly against the certified definitions.

## 7. Roles

| Role | Responsibility |
| --- | --- |
| Data owner | Approves definitions, classification and access |
| Data steward | Maintains the glossary, lineage and data dictionary |
| Risk lead | Approves cutoffs, runs fairness reviews |
| Analysts and underwriters | Use certified definitions, report issues |
