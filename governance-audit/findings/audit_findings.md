# Audit findings

Scope: code and documentation in the [CCUA capstone repo](https://github.com/faisalkhan-7/Capstone---Predictive-Credit-Risk-Analytics) (README sprint code and the final presentation). The data files and the SQLite database were not available, so every finding comes from reading the code and the deck, not from running queries.

Each finding lists the evidence, why it matters, and a recommendation.

---

## F1. "Default" is defined three different ways

| Where | Definition used |
| --- | --- |
| Sprint 1 cleaning | `Default` or `Charged Off` = 1. Every other status, including `Current` and `Late`, = 0. |
| Sprints 4 and 5 | Resolved loans only. Default = `Charged Off`, `Default`, `Does not meet the credit policy. Status:Charged Off`. Paid = `Fully Paid` and its credit-policy version. `Current`, `Late` and grace-period loans are excluded. |
| Sprint 7 pipeline and DAX | "Overall Default Rate" = share of loans with `risk_score > 0.5`. This is a model prediction, not an observed outcome. |

**Why it matters:** the same word gives three different numbers. Sprint 1 counts loans that have not finished as "not defaulted", which pushes the rate down. Sprint 7 reports a model score as if it were a historical outcome.

**Recommendation:** certify the Sprints 4 and 5 version as the one definition of **Default**: resolved loans only, including the credit-policy statuses. Rename the Sprint 7 measure to **Predicted High-Risk Share** and keep it separate from Default Rate.

---

## F2. The headline 40.68% default rate does not match the deck's own numbers

The deck reports a 40.68% "overall historical default rate". The same deck says the 1,303,638 resolved loans have a 4:1 paid-to-default ratio, which works out to about 20% defaults.

**Why it matters:** the headline number is about double what the deck's own modelling data implies. Given F1, it may come from the Sprint 7 model-score proxy or from a different population, but the repo does not say which.

**Recommendation:** trace the 40.68% back to its query, label which definition and population it uses, and restate it using the certified Default definition.

---

## F3. Risk-tier cutoffs in the deck differ from the decision code

| Source | Low / Approve | Medium / Review | High | Critical / Reject |
| --- | --- | --- | --- | --- |
| Final deck | under 0.35 | 0.35 to under 0.60 | 0.60 to 0.70 | 0.70 and up |
| Sprint 6 code | under 0.40 | 0.40 to 0.70 | (no separate tier) | above 0.70 |

**Why it matters:** an applicant with a score of 0.37 is "Medium, conditional approval" in the deck but auto-approved in the code. A score of exactly 0.70 is "Critical, automated denial" in the deck but sent to manual review in the code. When the documentation and the code disagree on who gets denied, the decision can't be audited.

**Recommendation:** certify the deck's four tiers, since that is what was presented to CCUA. Update the Sprint 6 logic to match and store the thresholds in one config table instead of hard-coding them.

---

## F4. Missing employment data is handled two different ways

- Sprint 5 drops rows with missing `emp_length_years`, with the comment that missing values should not be "silently treated as low risk".
- Sprint 9 runs `df["emp_length"].fillna(0)` before computing the correlation, which treats unknown employment as zero years.

**Why it matters:** the two sprints contradict each other, and Sprint 9's correlation is skewed by imputed zeros.

**Recommendation:** make "exclude, don't impute" the documented rule for missing employment length, and recompute the Sprint 9 correlation on complete cases.

---

## F5. Employment length has two column names and an undocumented conversion

Sprint 5 uses `emp_length_years` (numeric). Sprint 9 uses `emp_length` and passes it to `pd.cut` as a number. In the raw Lending Club data, `emp_length` is text such as `10+ years` and `< 1 year`, and Sprint 2 shows it that way.

**Why it matters:** a text-to-number conversion happened somewhere, but no code or documentation shows how `10+ years` or `< 1 year` became numbers.

**Recommendation:** document the conversion rule in the data dictionary and keep a single name (`emp_length_years`) for the numeric version.

---

## F6. Model scores are labelled as default rates

Sprint 9's comment reads `# Default rate by purpose`, but the code computes `avg_default_prob = mean(risk_score)`. The Sprint 9 wireframe KPI is also labelled "Avg Default Rate".

**Why it matters:** readers will take a predicted probability for an observed rate. This is the same problem as F1, in a different sprint.

**Recommendation:** label model outputs as "predicted" wherever they appear, in code, tables and dashboards.

---

## F7. Dim_Branch has no documented source

Sprint 8 joins to `Dim_Branch` (`branch_name`, `region`, `province`). The Lending Club dataset has no branch field, and the repo does not show where branch data came from.

**Why it matters:** it is a lineage gap. It is also a fair-lending concern, because `region` and `province` can act as proxies for protected groups, and they feed the Sprint 8 risk concentration tables.

**Recommendation:** document where `Dim_Branch` comes from and how loans were assigned to branches. Tag `region` and `province` as proxy-risk fields (see the classification file).

---

## F8. Underwriting decisions are overwritten on every run

Every pipeline writes with `to_sql(..., if_exists="replace")`, including `Fact_Underwriting_Decisions`, which holds an approve, review or reject decision for each application.

**Why it matters:** no history of decisions is kept. If a member asks why they were declined, or a regulator asks what the model decided last quarter, there is no record.

**Recommendation:** make the decisions table append-only, with a run timestamp, model version and threshold version on each row.

---

## F9. A demographic export option has no stated access control

The Sprint 7 export drawer includes a "demographic detail" report option. The deck lists role-based access control as future work.

**Why it matters:** demographic detail next to credit decisions is the most sensitive combination in the project.

**Recommendation:** restrict the demographic export to a named role and log each export (see the policy).

---

## Summary

| ID | Finding | Type | Severity |
| --- | --- | --- | --- |
| F1 | Three Default definitions | Metric definition | High |
| F2 | 40.68% headline does not reconcile | Metric definition | High |
| F3 | Tier cutoffs differ between deck and code | Decision logic | High |
| F8 | Decisions overwritten, no history | Auditability | High |
| F7 | Dim_Branch source unknown, proxy fields | Lineage, fair lending | Medium |
| F9 | Demographic export not access-controlled | Access | Medium |
| F4 | Missing employment handled two ways | Data quality | Medium |
| F6 | Model scores labelled as rates | Metric definition | Medium |
| F5 | Undocumented emp_length conversion | Documentation | Low |
